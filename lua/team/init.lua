--- team.nvim — a small plugin for tracking who owns what, and 1:1 notes.
---
--- Install as `lua/team/init.lua` in your config (or a plugin dir), then:
---
---   require('team').setup({ root = '~/notes/team' })
---
--- Conventions it expects:
---   Tasks   : `- [ ] Do the thing @sue +tag !2026-09-15` in ANY .md file under root
---   States  : [ ] open   [>] waiting   [?] maybe   [x] done   [-] dropped
---   Fences  : task lines inside ``` or ~~~ code blocks are ignored
---   People  : `<root>/people/<name>.md`, with a `## 1:1` section, newest entry first
---   Ignore  : `ignore = { 'archive/**' }` — globs, relative to root
---
--- Views toggle: running the same one again closes its window, and they redraw
--- themselves when you write any .md file under root.
---
--- Commands:
---   :TeamTasks [name]   open tasks (all, or for one person) -> quickfix
---   :TeamBoard          every open task grouped by owner    -> scratch buffer
---   :TeamUnowned        open tasks with no @owner           -> quickfix
---   :TeamMaybe [name]   [?] tasks, the someday pile          -> quickfix
---   :TeamOverdue [name] anything past its !due date          -> quickfix
---   :Team11 [name]      1:1 prep: person file + new dated entry + their tasks
---   :TeamCapture        prompt for a task and file it under a person

local M = {}

local uv = vim.uv or vim.loop

local config = {
  root = vim.fn.expand('~/notes/team'),
  people_dir = 'people',
  journal_heading = '1:1',
  tasks_heading = 'Tasks',
  -- glob patterns, matched against paths relative to root, e.g. 'archive/**'
  ignore = {},
  -- shown in the views in place of a task's `&<url>`
  link_marker = '↗',
  -- narrow 'complete' in notes buffers to the current file. The default scans
  -- other windows and every loaded *and unloaded* buffer, which prints
  -- "Scanning..." and repaints the cmdline on each keystroke. Set false to keep
  -- Neovim's default.
  quiet_completion = true,
  -- states considered "live" in the default views; `maybe` is deliberately out,
  -- so uncommitted work stays off the board — see :TeamMaybe
  active = { open = true, waiting = true },
}

local STATE = {
  [' '] = 'open',
  ['?'] = 'maybe',
  ['x'] = 'done',
  ['X'] = 'done',
  ['-'] = 'dropped',
  ['>'] = 'waiting',
}

local MARK = { open = ' ', maybe = '?', waiting = '>', done = 'x', dropped = '-' }

--------------------------------------------------------------------------------
-- Parsing
--------------------------------------------------------------------------------

--- Parse a single line into a task, or nil if it isn't one.
--- Owners/tags must be preceded by whitespace so `bob@example.com` isn't an owner.
---@return table|nil
local function parse_task(line)
  local indent, mark, text = line:match('^(%s*)[-*]%s+%[(.)%]%s*(.*)$')
  if not mark or not STATE[mark] then
    return nil
  end

  local padded = ' ' .. text
  local owners, tags = {}, {}
  for o in padded:gmatch('%s@([%w%.%-_]+)') do
    owners[#owners + 1] = o:lower()
  end
  for t in padded:gmatch('%s%+([%w%.%-_]+)') do
    tags[#tags + 1] = t:lower()
  end

  local title = padded
    :gsub('%s@[%w%.%-_]+', '')
    :gsub('%s%+[%w%.%-_]+', '')
    :gsub('%s!%d%d%d%d%-%d%d%-%d%d', '')
    :gsub('%s&%S+', '')
    :gsub('^%s+', '')
    :gsub('%s+$', '')

  return {
    state = STATE[mark],
    owners = owners,
    tags = tags,
    due = padded:match('%s!(%d%d%d%d%-%d%d%-%d%d)'),
    url = padded:match('%s&(%S+)'),
    title = title,
    text = text,
    indent = #indent,
  }
end

local warned_missing_root = false

--- Opening/closing delimiter of a fenced code block, or nil.
--- Follows CommonMark loosely: 3+ backticks or tildes, at most 3 leading spaces.
---@return string|nil char, integer|nil length
local function fence_delim(line)
  local indent, delim = line:match('^(%s*)(`+)')
  if not delim then
    indent, delim = line:match('^(%s*)(~+)')
  end
  if not delim or #indent > 3 or #delim < 3 then
    return nil
  end
  return delim:sub(1, 1), #delim
end

--- Compiled `config.ignore` globs. Rebuilt by `setup`.
local ignore_matchers = {}

local function build_ignores(patterns)
  local out = {}
  for _, pat in ipairs(patterns) do
    local ok, matcher = pcall(vim.glob.to_lpeg, pat)
    if ok then
      out[#out + 1] = matcher
    else
      vim.notify(('team.nvim: bad ignore glob %q'):format(pat), vim.log.levels.ERROR)
    end
  end
  return out
end

--- `relpath` is relative to root, so globs read the way you'd write them.
local function ignored(relpath)
  for _, matcher in ipairs(ignore_matchers) do
    if matcher:match(relpath) then
      return true
    end
  end
  return false
end

local function read_lines(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and lines or {}
end

--- Walk root and collect every task in every markdown file.
---@return table[] list of tasks with `path` and `lnum` attached
local function scan()
  local tasks = {}
  local root = config.root

  -- Missing root isn't fatal: the write paths (`ensure_person_file`) create it on
  -- demand. Warn once so a typo'd `root` still surfaces, then read as empty.
  if not uv.fs_stat(root) then
    if not warned_missing_root then
      warned_missing_root = true
      vim.notify(('team.nvim: root does not exist yet: %s'):format(root), vim.log.levels.WARN)
    end
    return tasks
  end

  for name, type_ in vim.fs.dir(root, { depth = 8 }) do
    if type_ == 'file' and name:match('%.md$') and not ignored(name) then
      local path = vim.fs.joinpath(root, name)
      -- Checklists pasted into a code block are examples, not work: skip them.
      local fence_char, fence_len
      for lnum, line in ipairs(read_lines(path)) do
        local char, len = fence_delim(line)
        if fence_char then
          -- only a matching delimiter, at least as long, closes the block
          if char == fence_char and len >= fence_len then
            fence_char, fence_len = nil, nil
          end
        elseif char then
          fence_char, fence_len = char, len
        else
          local task = parse_task(line)
          if task then
            task.path = path
            task.lnum = lnum
            -- a task in people/sue.md with no explicit @owner belongs to sue
            local person = name:match('^' .. config.people_dir .. '/(.+)%.md$')
            if person and #task.owners == 0 then
              task.owners = { person:lower() }
            end
            tasks[#tasks + 1] = task
          end
        end
      end
    end
  end

  return tasks
end

local function today()
  return os.date('%Y-%m-%d')
end

--- Whole days a task is past its due date; nil if undated, done, or not yet due.
--- ISO dates compare correctly as strings, so the cheap test comes first.
local function days_over(task)
  if not task.due or not config.active[task.state] then
    return nil
  end
  local now = today()
  if task.due >= now then
    return nil
  end
  local function stamp(iso)
    local y, m, d = iso:match('^(%d%d%d%d)-(%d%d)-(%d%d)$')
    -- midday, so a DST shift can't move the difference across a day boundary
    return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  end
  return math.floor(os.difftime(stamp(now), stamp(task.due)) / 86400)
end

--- `- [ ] Title  !2026-08-20 (7d over)` — the rendering used by the views.
local function render_task(task)
  local over = days_over(task)
  local due = task.due and ('  !' .. task.due) or ''
  local late = over and (' (%dd over)'):format(over) or ''
  -- a marker, not the URL: the views are for scanning, and `gl` opens it
  local link = task.url and '  ' .. config.link_marker or ''
  return ('- [%s] %s%s%s%s'):format(MARK[task.state], task.title, link, due, late)
end

local function is_active(task)
  return config.active[task.state] == true
end

local function owned_by(task, person)
  for _, o in ipairs(task.owners) do
    if o == person then
      return true
    end
  end
  return false
end

local function sort_tasks(tasks)
  table.sort(tasks, function(a, b)
    if (a.due ~= nil) ~= (b.due ~= nil) then
      return a.due ~= nil -- dated work first
    end
    if a.due and b.due and a.due ~= b.due then
      return a.due < b.due
    end
    return a.title < b.title
  end)
  return tasks
end

--------------------------------------------------------------------------------
-- People
--------------------------------------------------------------------------------

local function people_path(person)
  return vim.fs.joinpath(config.root, config.people_dir, person:lower() .. '.md')
end

--- Names discovered from people/*.md, plus anyone mentioned as an @owner.
local function known_people()
  local set = {}
  local dir = vim.fs.joinpath(config.root, config.people_dir)
  if uv.fs_stat(dir) then
    for name, type_ in vim.fs.dir(dir) do
      if type_ == 'file' and name:match('%.md$') then
        set[name:gsub('%.md$', ''):lower()] = true
      end
    end
  end
  for _, task in ipairs(scan()) do
    for _, o in ipairs(task.owners) do
      set[o] = true
    end
  end
  return vim.tbl_keys(set)
end

local function ensure_person_file(person)
  local path = people_path(person)
  if uv.fs_stat(path) then
    return path
  end
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile({
    '# ' .. person:sub(1, 1):upper() .. person:sub(2),
    '',
    '## ' .. config.tasks_heading,
    '',
    '## ' .. config.journal_heading,
    '',
  }, path)
  return path
end

--------------------------------------------------------------------------------
-- Highlighting
--------------------------------------------------------------------------------

local ns = vim.api.nvim_create_namespace('team.nvim')

--- Fallbacks, so the plugin is legible under any colorscheme. `default = true`
--- means an explicit definition (bilgewaters has one) always wins.
local function define_highlights()
  local defaults = {
    TeamOwner = 'Identifier',
    TeamTag = 'Special',
    TeamDue = 'Constant',
    TeamOverdue = 'DiagnosticError',
    TeamLink = 'Comment',
  }
  for group, target in pairs(defaults) do
    vim.api.nvim_set_hl(0, group, { link = target, default = true })
  end
end

--- Token positions within a task line, as {group, start_col, end_col} triples.
--- Byte offsets, 0-based, end exclusive — what extmarks want.
local function tokens(line)
  local task = parse_task(line)
  if not task then
    return {}
  end
  local out = {}
  local function collect(pattern, group)
    local from = 1
    while true do
      local s, e = line:match(pattern, from)
      if not s then
        return
      end
      out[#out + 1] = { group, s - 1, e - 1 }
      from = e
    end
  end
  collect('%s()@[%w%.%-_]+()', 'TeamOwner')
  collect('%s()%+[%w%.%-_]+()', 'TeamTag')
  collect('%s()!%d%d%d%d%-%d%d%-%d%d()', days_over(task) and 'TeamOverdue' or 'TeamDue')
  collect('()%(%d+d over%)()', 'TeamOverdue')
  collect('%s()&%S+()', 'TeamLink')
  collect('()' .. vim.pesc(config.link_marker) .. '()', 'TeamLink')
  return out
end

--- Paint one line, 0-indexed.
local function highlight_line(buf, row)
  vim.api.nvim_buf_clear_namespace(buf, ns, row, row + 1)
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
  if not line then
    return
  end
  for _, tok in ipairs(tokens(line)) do
    vim.api.nvim_buf_set_extmark(buf, ns, row, tok[2], {
      end_col = tok[3],
      hl_group = tok[1],
    })
  end
end

--- Paint owners, tags and dates across `buf`.
local function highlight_buf(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    highlight_line(buf, i - 1)
  end
end

--------------------------------------------------------------------------------
-- Output: quickfix and scratch buffers
--------------------------------------------------------------------------------

--- Window currently showing the scratch view `name`, or nil.
local function scratch_win(name)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)) == name then
      return win
    end
  end
end

local function to_quickfix(tasks, title)
  -- toggle: same view already on screen closes it. A *different* view replaces
  -- it, so :TeamMaybe over :TeamTasks switches rather than closing.
  local qf = vim.fn.getqflist({ title = 0, winid = 0 })
  if qf.winid ~= 0 and qf.title == title then
    vim.cmd('cclose')
    return
  end
  if #tasks == 0 then
    vim.notify('team.nvim: nothing to show — ' .. title, vim.log.levels.INFO)
    return
  end
  local items = {}
  for _, t in ipairs(tasks) do
    local prefix = t.state ~= 'open' and ('[%s] '):format(t.state) or ''
    local due = t.due and (' (due ' .. t.due .. ')') or ''
    items[#items + 1] = {
      filename = t.path,
      lnum = t.lnum,
      text = prefix .. t.title .. due,
    }
  end
  vim.fn.setqflist({}, ' ', { title = title, items = items })
  vim.cmd('botright copen')
end

--- Open `path` in the current window, or focus a window already showing it.
--- Plain `:edit` would re-render a file that's already on screen, and fails
--- outright (E37) when that buffer has unwritten changes.
--- Loaded buffer for `path`, or nil. Compares resolved paths: a buffer opened
--- through a symlinked directory carries the resolved name, which won't match
--- `path` textually.
local function buf_for(path)
  local want = uv.fs_realpath(path) or path
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if vim.api.nvim_buf_is_loaded(buf) and (uv.fs_realpath(name) or name) == want then
      return buf
    end
  end
end

--- Contents of `path`, preferring a loaded buffer so unwritten edits show.
local function lines_of(path)
  local buf = buf_for(path)
  if buf then
    return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  end
  return read_lines(path)
end

local function open_file(path)
  local buf = buf_for(path)
  if buf then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == buf then
        vim.api.nvim_set_current_win(win)
        return buf
      end
    end
    vim.api.nvim_win_set_buf(0, buf)
    return buf
  end
  vim.cmd('edit ' .. vim.fn.fnameescape(path))
  return vim.api.nvim_get_current_buf()
end

--- Open views, by scratch buffer name -> render function. Kept so a view can be
--- redrawn in place when the underlying notes change.
local views = {}

--- Jump tables, by buffer. Held outside the `<CR>` mapping so a redraw can
--- swap in fresh line numbers without re-creating the mapping.
local jump_tables = {}

--- Write `lines` into the scratch buffer shown in `win`, preserving the cursor
--- and the read-only flag.
local function paint(win, buf, lines, jumps)
  jump_tables[buf] = jumps
  local view = vim.api.nvim_win_call(win, vim.fn.winsaveview)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_win_call(win, function()
    vim.fn.winrestview(view)
  end)
  highlight_buf(buf)
end

--- Redraw every open view. Touches no windows, so it never steals focus.
local function refresh_views()
  for name, render in pairs(views) do
    local win = scratch_win(name)
    if win then
      paint(win, vim.api.nvim_win_get_buf(win), render())
    else
      views[name] = nil -- closed since; stop tracking it
    end
  end
end

--- Show a scratch view. `render` returns `lines, jumps`, where `jumps` maps
--- buffer lnum -> {path, lnum}; it is kept so the view can be redrawn later.
--- Calling this for a view already on screen toggles it closed.
local function scratch(name, render)
  local open = scratch_win(name)
  if open then
    views[name] = nil
    vim.api.nvim_win_close(open, false)
    return nil
  end
  views[name] = render

  local lines, jumps = render()
  local buf = vim.fn.bufnr('^' .. name .. '$')
  if buf == -1 or not vim.api.nvim_buf_is_valid(buf) then
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, name)
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = 'markdown'
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = 'wipe'
  jump_tables[buf] = jumps

  pcall(vim.keymap.del, 'n', '<CR>', { buffer = buf })
  vim.keymap.set('n', '<CR>', function()
    local target = (jump_tables[buf] or {})[vim.fn.line('.')]
    if target then
      vim.cmd('wincmd p')
      open_file(target.path)
      vim.api.nvim_win_set_cursor(0, { target.lnum, 0 })
    end
  end, { buffer = buf, desc = 'Jump to task' })
  vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = buf })
  highlight_buf(buf)

  -- Open the split *with* the buffer already in it. Going via `:vsplit` would
  -- clone the current file into the new window and render it, then immediately
  -- replace it — one wasted repaint of whatever you were looking at.
  vim.api.nvim_open_win(buf, true, {
    win = 0,
    split = vim.o.splitright and 'right' or 'left',
  })
  return buf
end

--------------------------------------------------------------------------------
-- Commands
--------------------------------------------------------------------------------

function M.tasks(person)
  local out = {}
  for _, t in ipairs(scan()) do
    if is_active(t) and (not person or owned_by(t, person:lower())) then
      out[#out + 1] = t
    end
  end
  to_quickfix(sort_tasks(out), person and ('Tasks — ' .. person) or 'Open tasks')
end

function M.unowned()
  local out = {}
  for _, t in ipairs(scan()) do
    if is_active(t) and #t.owners == 0 then
      out[#out + 1] = t
    end
  end
  to_quickfix(sort_tasks(out), 'Unowned tasks')
end

--- Everything past its due date, soonest-overdue last.
function M.overdue(person)
  local out = {}
  for _, t in ipairs(scan()) do
    if days_over(t) and (not person or owned_by(t, person:lower())) then
      out[#out + 1] = t
    end
  end
  to_quickfix(sort_tasks(out), person and ('Overdue — ' .. person) or 'Overdue tasks')
end

--- Tasks parked as `[?]` — the someday pile, kept out of the default views.
function M.maybe(person)
  local out = {}
  for _, t in ipairs(scan()) do
    if t.state == 'maybe' and (not person or owned_by(t, person:lower())) then
      out[#out + 1] = t
    end
  end
  to_quickfix(sort_tasks(out), person and ('Maybe — ' .. person) or 'Maybe tasks')
end

--- The 1:1 side panel: their open tasks, then what was said last time.
local function panel_lines(person)
  local out = {}
  for _, t in ipairs(scan()) do
    if is_active(t) and owned_by(t, person) then
      out[#out + 1] = t
    end
  end
  sort_tasks(out)

  local panel, jumps = { '# ' .. person, '' }, {}

  -- overdue is pulled out of the open list rather than repeated above it, so
  -- every task appears exactly once
  local late, rest = {}, {}
  for _, t in ipairs(out) do
    table.insert(days_over(t) and late or rest, t)
  end

  local function section(title, list)
    if #list == 0 then
      return
    end
    panel[#panel + 1] = ('## %s (%d)'):format(title, #list)
    for _, t in ipairs(list) do
      panel[#panel + 1] = render_task(t)
      jumps[#panel] = { path = t.path, lnum = t.lnum, url = t.url }
    end
    panel[#panel + 1] = ''
  end

  section('Overdue', late)
  section('Open', rest)

  -- previous 1:1 entry, for continuity
  local fresh = lines_of(people_path(person))
  local seen, in_journal = 0, false
  for i = 1, #fresh do
    local h2, h3 = fresh[i]:match('^##%s+(.+)$'), fresh[i]:match('^###%s+(.+)$')
    if h2 and not fresh[i]:match('^###') then
      if in_journal then break end
      in_journal = h2:find(config.journal_heading, 1, true) ~= nil
    elseif in_journal and h3 then
      seen = seen + 1
      if seen > 2 then break end
      -- entry 1 is the one we just created for today; entry 2 is "last time"
      if seen == 2 then
        panel[#panel + 1] = '## Last time — ' .. h3
      end
    elseif in_journal and seen == 2 then
      panel[#panel + 1] = fresh[i]
    end
  end

  return panel, jumps
end

local function board_lines()
  local by_owner, unowned = {}, {}
  for _, t in ipairs(scan()) do
    if is_active(t) then
      if #t.owners == 0 then
        unowned[#unowned + 1] = t
      end
      for _, o in ipairs(t.owners) do
        by_owner[o] = by_owner[o] or {}
        table.insert(by_owner[o], t)
      end
    end
  end

  local names = vim.tbl_keys(by_owner)
  table.sort(names)
  if #unowned > 0 then
    names[#names + 1] = 'unowned'
    by_owner.unowned = unowned
  end

  local lines, jumps = { '# Board — ' .. os.date('%Y-%m-%d'), '' }, {}
  for _, name in ipairs(names) do
    local list = sort_tasks(by_owner[name])
    lines[#lines + 1] = ('## %s (%d)'):format(name, #list)
    for _, t in ipairs(list) do
      lines[#lines + 1] = render_task(t)
      jumps[#lines] = { path = t.path, lnum = t.lnum, url = t.url }
    end
    lines[#lines + 1] = ''
  end

  return lines, jumps
end

function M.board()
  scratch('team://board', board_lines)
end

--- 1:1 prep: open the person's file at a fresh dated entry, with their open
--- tasks in a side buffer.
function M.one_on_one(person)
  person = person:lower()

  -- toggle off before doing any work: no point re-opening the file and adding a
  -- dated entry just to close the panel again
  local open = scratch_win('team://' .. person)
  if open then
    vim.api.nvim_win_close(open, false)
    return
  end

  local path = ensure_person_file(person)

  local buf = open_file(path)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local today = os.date('%Y-%m-%d')

  -- find the journal heading
  local heading_at
  for i, l in ipairs(lines) do
    local h2 = l:match('^##%s+(.+)$')
    if h2 and h2:find(config.journal_heading, 1, true) then
      heading_at = i
      break
    end
  end
  if not heading_at then
    vim.api.nvim_buf_set_lines(buf, -1, -1, false, { '', '## ' .. config.journal_heading, '' })
    heading_at = #vim.api.nvim_buf_get_lines(buf, 0, -1, false) - 1
  end

  -- today's entry already there? jump to it rather than adding a second one
  local existing
  for i = heading_at + 1, #lines do
    local h3 = lines[i]:match('^###%s+(.+)$')
    if h3 then
      if vim.trim(h3) == today then
        existing = i
      end
      break
    end
  end

  local cursor
  if existing then
    cursor = existing + 1
  else
    vim.api.nvim_buf_set_lines(buf, heading_at, heading_at, false, { '', '### ' .. today, '- ' })
    cursor = heading_at + 3
  end
  vim.api.nvim_win_set_cursor(0, { cursor, #(vim.fn.getline(cursor)) })

  scratch('team://' .. person, function()
    return panel_lines(person)
  end)
  vim.cmd('wincmd p')
end


--- Prompt for a task and append it under a person's Tasks heading.
function M.capture()
  vim.ui.select(known_people(), { prompt = 'Owner: ' }, function(person)
    if not person then
      return
    end
    vim.ui.input({ prompt = 'Task: ' }, function(text)
      if not text or text == '' then
        return
      end
      local path = ensure_person_file(person)
      local lines = read_lines(path)
      local at = #lines
      for i, l in ipairs(lines) do
        local h2 = l:match('^##%s+(.+)$')
        if h2 and h2:find(config.tasks_heading, 1, true) then
          at = i
          break
        end
      end
      table.insert(lines, at + 1, ('- [ ] %s @%s'):format(text, person))
      vim.fn.writefile(lines, path)
      vim.notify(('team.nvim: assigned to %s'):format(person))
    end)
  end)
end

--- Cycle the checkbox on the current line: open -> done -> waiting -> open.
function M.cycle()
  local line = vim.api.nvim_get_current_line()
  local mark = line:match('^%s*[-*]%s+%[(.)%]')
  if not mark or not STATE[mark] then
    return
  end
  local next_mark = ({ open = 'x', done = '>', waiting = ' ', dropped = ' ', maybe = ' ' })[STATE[mark]]
  vim.api.nvim_set_current_line(
    (line:gsub('%[' .. vim.pesc(mark) .. '%]', '[' .. next_mark .. ']', 1))
  )
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

function M.setup(opts)
  config = vim.tbl_deep_extend('force', config, opts or {})
  config.root = vim.fn.expand(config.root)
  warned_missing_root = false
  ignore_matchers = build_ignores(config.ignore)

  local function complete()
    return known_people()
  end

  local cmd = vim.api.nvim_create_user_command
  cmd('TeamTasks', function(a)
    M.tasks(a.args ~= '' and a.args or nil)
  end, { nargs = '?', complete = complete })
  cmd('TeamBoard', M.board, {})
  cmd('TeamUnowned', M.unowned, {})
  cmd('TeamOverdue', function(a)
    M.overdue(a.args ~= '' and a.args or nil)
  end, { nargs = '?', complete = complete })
  cmd('TeamMaybe', function(a)
    M.maybe(a.args ~= '' and a.args or nil)
  end, { nargs = '?', complete = complete })
  cmd('TeamCapture', M.capture, {})
  cmd('Team11', function(a)
    if a.args ~= '' then
      return M.one_on_one(a.args)
    end
    vim.ui.select(known_people(), { prompt = '1:1 with: ' }, function(p)
      if p then
        M.one_on_one(p)
      end
    end)
  end, { nargs = '?', complete = complete })

  vim.keymap.set('n', '<leader>tb', M.board, { desc = 'Team board' })
  vim.keymap.set('n', '<leader>tt', function() M.tasks() end, { desc = 'Team tasks' })
  vim.keymap.set('n', '<leader>t1', '<cmd>Team11<CR>', { desc = '1:1 prep' })
  vim.keymap.set('n', '<leader>ta', M.capture, { desc = 'Add (capture) task' })
  vim.keymap.set('n', '<leader>tm', function() M.maybe() end, { desc = 'Maybe tasks' })
  vim.keymap.set('n', '<leader>to', function() M.overdue() end, { desc = 'Overdue tasks' })

  local group = vim.api.nvim_create_augroup('team.nvim', { clear = true })

  -- keep open views in step with the notes as you write them
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = group,
    pattern = '*.md',
    callback = function(ev)
      local path = vim.api.nvim_buf_get_name(ev.buf)
      local root = uv.fs_realpath(config.root)
      path = uv.fs_realpath(path) or path
      if root and vim.startswith(path, root .. '/') then
        refresh_views()
      end
    end,
  })

  define_highlights()
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = define_highlights, -- `highlight clear` wipes them on every reload
  })

  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    pattern = 'markdown',
    callback = function(ev)
      vim.keymap.set('n', '<leader>tc', M.cycle, { buffer = ev.buf, desc = 'Cycle checkbox' })

      -- only colour notes under root; other markdown is left alone
      local path = vim.api.nvim_buf_get_name(ev.buf)
      local root = uv.fs_realpath(config.root)
      if not root or not vim.startswith(uv.fs_realpath(path) or path, root .. '/') then
        return
      end
      if config.quiet_completion then
        vim.bo[ev.buf].complete = '.'
      end

      highlight_buf(ev.buf)

      -- While typing, repaint only the line under the cursor. Clearing and
      -- re-marking the whole buffer on every keystroke is a redraw you can see.
      vim.api.nvim_create_autocmd('TextChangedI', {
        group = group,
        buffer = ev.buf,
        callback = function()
          highlight_line(ev.buf, vim.api.nvim_win_get_cursor(0)[1] - 1)
        end,
      })
      vim.api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave' }, {
        group = group,
        buffer = ev.buf,
        callback = function()
          highlight_buf(ev.buf)
        end,
      })
    end,
  })
end

return M
