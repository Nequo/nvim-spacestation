--- team.nvim — private 1:1 notes for a handful of direct reports.
---
---   require('team').setup({ root = '~/notes/team' })
---
--- One file per person, `<root>/people/<name>.md`, four sections: Agenda (what
--- to raise next time), Waiting for (what they owe you), I owe (the reverse),
--- and 1:1 (`### yyyymmdd` entries, newest first). Items are list lines stamped
--- with the day they were added: `- 20260812 vendor ticket update +oncall`.
---
--- Not a task tracker — work with a deadline and an audience belongs on the
--- shared board. See AGENTS.md for the whole design.
---
---   :Team          <leader>tt  everyone: cadence and what's open
---   :TeamStandup   <leader>ts  standups/YYYY/MM/DD.md, last one beside it
---   :Team11 [name] <leader>t1  their file at today's entry, panel beside it
---   :TeamAdd [list]<leader>ta  add to Agenda ( tw waiting, to owe )
---   :TeamResolve   <leader>tx  move the item under the cursor into today
---   <CR> / q                   in a view: jump to the line / go back

local M = {}

local uv = vim.uv or vim.loop

local config = {
  root = vim.fn.expand('~/notes/team'),
  people_dir = 'people',
  standups_dir = 'standups',
  standup_sections = { 'Yesterday', 'Today' },
  standup_exclude = {},
  -- rename these and the parser follows; the keys are what the code speaks
  headings = {
    agenda = 'Agenda',
    waiting = 'Waiting for',
    owe = 'I owe',
    journal = '1:1',
  },
  -- an item outstanding this long is flagged in the views
  stale_days = 14,
  -- someone you haven't sat down with in this long is flagged
  cadence_days = 14,
  -- narrow 'complete' in notes buffers to the current file. The default scans
  -- other windows and every loaded *and unloaded* buffer, which prints
  -- "Scanning..." and repaints the cmdline on each keystroke. Set false to keep
  -- Neovim's default.
  quiet_completion = true,
}

--- The three item lists, in the order they're shown.
local LISTS = { 'agenda', 'waiting', 'owe' }

--------------------------------------------------------------------------------
-- Dates
--------------------------------------------------------------------------------

local function today()
  return os.date('%Y%m%d')
end

--- yyyymmdd -> epoch. Midday, so a DST shift can't move a difference across a
--- day boundary.
local function stamp(date)
  local y, m, d = date:match('^(%d%d%d%d)(%d%d)(%d%d)$')
  return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
end

--- Whole days from `date` until today; nil if that isn't a date. Old notes were
--- dated yyyy-mm-dd, which is why this can't assume.
local function days_ago(date)
  if type(date) ~= 'string' or not date:match('^%d%d%d%d%d%d%d%d$') then
    return nil
  end
  return math.max(0, math.floor(os.difftime(stamp(today()), stamp(date)) / 86400))
end

--------------------------------------------------------------------------------
-- Files and buffers
--------------------------------------------------------------------------------

local function read_lines(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and lines or {}
end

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

--- Replace `path` with `lines`, going through a loaded buffer when there is one
--- — writing the file behind an open buffer would either be clobbered by the
--- next `:w` or set off E211.
---@return boolean unsaved true if the change is sitting in a modified buffer
local function write_lines(path, lines)
  local buf = buf_for(path)
  if not buf then
    vim.fn.writefile(lines, path)
    return false
  end
  local dirty = vim.bo[buf].modified
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if dirty then
    -- their unwritten edits are in there too; saving is theirs to do
    return true
  end
  vim.api.nvim_buf_call(buf, function()
    vim.cmd('silent noautocmd write')
  end)
  return false
end

--------------------------------------------------------------------------------
-- Parsing
--------------------------------------------------------------------------------

--- Parse one person's file.
---
--- Items are `- yyyymmdd text`, with the date optional so a line you typed by
--- hand still counts. Journal entries carry their body lines for the panel, and
--- `last` — the final line with anything on it, which is where the next note
--- goes.
---@param lines string[]
---@return table lists  agenda|waiting|owe -> { {lnum, date, text} }
---@return table entries  journal entries in file order: { {lnum, date, last, lines} }
---@return table heads  section key -> {lnum, last}, where `last` is its final item
local function parse_person(lines)
  local lists, entries, heads = {}, {}, {}
  for _, key in ipairs(LISTS) do
    lists[key] = {}
  end

  local by_heading = {}
  for key, heading in pairs(config.headings) do
    by_heading[vim.trim(heading):lower()] = key
  end

  local current, entry
  for lnum, line in ipairs(lines) do
    local h2 = line:match('^##%s+(.+)$')
    local h3 = line:match('^###%s+(.+)$')
    if h2 then
      current, entry = by_heading[vim.trim(h2):lower()], nil
      if current then
        heads[current] = { lnum = lnum }
      end
    elseif h3 and current == 'journal' then
      entry = { lnum = lnum, date = vim.trim(h3), last = lnum, lines = {} }
      entries[#entries + 1] = entry
    elseif entry then
      entry.lines[#entry.lines + 1] = line
      if vim.trim(line) ~= '' then
        entry.last = lnum
      end
    elseif current and lists[current] then
      local date, text = line:match('^%s*[-*]%s+(%d%d%d%d%d%d%d%d)%s+(.+)$')
      if not date then
        text = line:match('^%s*[-*]%s+(.+)$')
      end
      if text and vim.trim(text) ~= '' then
        local list = lists[current]
        list[#list + 1] = { lnum = lnum, date = date, text = vim.trim(text) }
        heads[current].last = lnum
      end
    end
  end

  return lists, entries, heads
end

--------------------------------------------------------------------------------
-- People
--------------------------------------------------------------------------------

--- The name a person's notes are keyed on, and so the name of their file:
--- lowercase, with spaces hyphenated. Empty when there's nothing usable in it.
local function person_key(name)
  return (vim.trim(name or ''):lower():gsub('%s+', '-'))
end

local function people_path(person)
  return vim.fs.joinpath(config.root, config.people_dir, person_key(person) .. '.md')
end

--- Everyone with a file, sorted, so the pickers don't reshuffle between calls.
local function known_people()
  local names = {}
  local dir = vim.fs.joinpath(config.root, config.people_dir)
  if uv.fs_stat(dir) then
    for name, type_ in vim.fs.dir(dir) do
      if type_ == 'file' and name:match('%.md$') then
        names[#names + 1] = name:gsub('%.md$', ''):lower()
      end
    end
  end
  table.sort(names)
  return names
end

local function ensure_person_file(person)
  local path = people_path(person)
  if uv.fs_stat(path) then
    return path
  end
  -- 'sue-perkins' is the key; 'Sue Perkins' is what you want to read
  local title = (person:gsub('-', ' '):gsub('%S+', function(word)
    return word:sub(1, 1):upper() .. word:sub(2)
  end))
  local lines = { '# ' .. title, '' }
  for _, key in ipairs(LISTS) do
    vim.list_extend(lines, { '## ' .. config.headings[key], '' })
  end
  vim.list_extend(lines, { '## ' .. config.headings.journal, '' })
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(lines, path)
  return path
end

local NEW_PERSON = '+ new person'

--- Choose a person: anyone already known, or a name typed in. Starting from an
--- empty notes tree there is nobody to list, so this goes straight to the
--- prompt — otherwise the very first 1:1 would have no way in.
local function pick_person(prompt, cb)
  local function ask()
    vim.ui.input({ prompt = 'New person: ' }, function(name)
      local person = person_key(name)
      if person == '' then
        return -- cancelled, or nothing but whitespace
      end
      if person:find('[/\\]') then
        vim.notify(('team.nvim: not a usable name: %q'):format(name), vim.log.levels.ERROR)
        return
      end
      cb(person)
    end)
  end

  local people = known_people()
  if #people == 0 then
    return ask()
  end
  people[#people + 1] = NEW_PERSON
  vim.ui.select(people, { prompt = prompt }, function(choice)
    if choice == NEW_PERSON then
      ask()
    elseif choice then
      cb(choice)
    end
  end)
end

--------------------------------------------------------------------------------
-- Writing
--------------------------------------------------------------------------------

--- Make sure `lines` has today's journal entry, adding the heading too if the
--- file predates it.
---@return string[] lines, integer last  the entry's final line — where a note goes
local function ensure_today(lines)
  local _, entries, heads = parse_person(lines)
  local now = today()
  for _, e in ipairs(entries) do
    if e.date == now then
      return lines, e.last
    end
  end

  local at = heads.journal and heads.journal.lnum
  if not at then
    vim.list_extend(lines, { '', '## ' .. config.headings.journal })
    at = #lines
  end
  table.insert(lines, at + 1, '')
  table.insert(lines, at + 2, '### ' .. now)
  return lines, at + 2
end

--- Append `text` to one of a person's lists, stamped with today.
local function add_item(person, key, text)
  local path = ensure_person_file(person)
  local lines = lines_of(path)
  local _, _, heads = parse_person(lines)
  local item = ('- %s %s'):format(today(), text)

  local head = heads[key]
  if head then
    table.insert(lines, (head.last or head.lnum) + 1, item)
  else
    -- section missing: put it above the journal, where the template has it
    local block = { '## ' .. config.headings[key], item, '' }
    local at = heads.journal and heads.journal.lnum - 1 or #lines
    for i, l in ipairs(block) do
      table.insert(lines, at + i, l)
    end
  end

  local unsaved = write_lines(path, lines)
  local note = unsaved and ' (buffer unsaved)' or ''
  vim.notify(('team.nvim: %s — %s%s'):format(config.headings[key], person, note))
end

--------------------------------------------------------------------------------
-- Highlighting
--------------------------------------------------------------------------------

local ns = vim.api.nvim_create_namespace('team.nvim')

--- Fallbacks, so the plugin is legible under any colorscheme. `default = true`
--- means an explicit definition (bilgewaters has one) always wins.
local function define_highlights()
  local defaults = {
    TeamDate = 'Comment',
    TeamStale = 'DiagnosticWarn',
    TeamTag = 'Special',
  }
  for group, target in pairs(defaults) do
    vim.api.nvim_set_hl(0, group, { link = target, default = true })
  end
end

--- Paint rows [first, last) — 0-indexed, `last` exclusive. Notes files are left
--- to the markdown syntax; only the views are ours to colour. Positions come
--- from `()` captures: 1-based and inclusive, where extmarks want 0-based and
--- exclusive.
local function highlight(buf, first, last)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, first, last)
  for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, first, last, false)) do
    local row = first + i - 1
    local function mark(group, from, to)
      if from and to > from then
        vim.api.nvim_buf_set_extmark(buf, ns, row, from - 1, {
          end_col = to - 1,
          hl_group = group,
        })
      end
    end

    local at = 1
    while true do
      local s, e = line:match('%s()%+[%w%.%-_/]+()', at)
      if not s then
        break
      end
      mark('TeamTag', s, e)
      at = e
    end

    -- `(12d)`: how long an item has been sitting
    local s, days, e = line:match('%s()%((%d+)d%)()')
    mark(tonumber(days or -1) >= config.stale_days and 'TeamStale' or 'TeamDate', s, e)

    -- `last 1:1 14d ago`
    local ss, since, se = line:match('%s()(%d+)d ago()')
    mark(tonumber(since or -1) >= config.cadence_days and 'TeamStale' or 'TeamDate', ss, se)
  end
end

--------------------------------------------------------------------------------
-- Views
--------------------------------------------------------------------------------

--- Window currently showing the scratch view `name`, or nil.
local function scratch_win(name)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)) == name then
      return win
    end
  end
end

--- Open `path` in the current window, or focus a window already showing it.
--- Plain `:edit` would re-render a file that's already on screen, and fails
--- outright (E37) when that buffer has unwritten changes.
---
--- Every file this plugin opens is one of its own notes files, so this is also
--- where they get set up for typing in.
local function open_file(path)
  local buf, at = buf_for(path), nil
  if buf then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == buf then
        at = win
        break
      end
    end
    if at then
      vim.api.nvim_set_current_win(at)
    else
      vim.api.nvim_win_set_buf(0, buf)
    end
  else
    vim.cmd('edit ' .. vim.fn.fnameescape(path))
    buf = vim.api.nvim_get_current_buf()
  end

  -- 'complete' scans other windows and every loaded *and unloaded* buffer by
  -- default. With completion that triggers as you type (mini.completion falls
  -- back to <C-n> where there's no LSP) that prints "Scanning..." and repaints
  -- the cmdline on every keystroke — a flicker you can see. These are prose
  -- files: the buffer you're in is enough.
  if config.quiet_completion then
    vim.bo[buf].complete = '.'
  end
  return buf
end

--- Open views, by scratch buffer name -> render function. Kept so a view can be
--- redrawn in place when the underlying notes change.
local views = {}

--- Jump tables, by buffer. Held outside the `<CR>` mapping so a redraw can
--- swap in fresh line numbers without re-creating the mapping.
local jump_tables = {}

--- What a window was showing before a view took it over, by window id, so `q`
--- can put it back — buffer and cursor both.
local restore = {}

--- Give `win` its previous buffer back, or close it if the view opened its own
--- window. `bufhidden = 'wipe'` on the scratch buffer does the teardown.
local function close_view(name, win)
  views[name] = nil
  local prev = restore[win]
  restore[win] = nil
  if not prev then
    vim.api.nvim_win_close(win, false)
    return
  end
  if vim.api.nvim_buf_is_valid(prev.buf) then
    vim.api.nvim_win_set_buf(win, prev.buf)
    vim.api.nvim_win_call(win, function()
      vim.fn.winrestview(prev.view)
    end)
  else
    -- whatever was here has been closed since; an empty buffer beats closing a
    -- window the user didn't ask us to open
    vim.api.nvim_win_call(win, function()
      vim.cmd('enew')
    end)
  end
end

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
  highlight(buf, 0, vim.api.nvim_buf_line_count(buf))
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
---
--- `inplace` takes over the current window instead of opening a split, and `q`
--- goes back to what was there — the lists read as somewhere you visit, where
--- the 1:1 panel is something you keep beside the notes you're typing.
local function scratch(name, render, inplace)
  local open = scratch_win(name)
  if open then
    close_view(name, open)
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
    if not target then
      return
    end
    if inplace then
      -- jumping is leaving on purpose: drop the way back rather than have `q`
      -- in the file you landed in mean something
      local win = vim.api.nvim_get_current_win()
      views[name], restore[win] = nil, nil
    else
      vim.cmd('wincmd p')
    end
    open_file(target.path)
    vim.api.nvim_win_set_cursor(0, { target.lnum, 0 })
  end, { buffer = buf, desc = 'Jump to line' })
  vim.keymap.set('n', 'q', function()
    close_view(name, vim.api.nvim_get_current_win())
  end, { buffer = buf, desc = 'Close view' })
  highlight(buf, 0, #lines)

  if inplace then
    local win = vim.api.nvim_get_current_win()
    restore[win] = { buf = vim.api.nvim_win_get_buf(win), view = vim.fn.winsaveview() }
    vim.api.nvim_win_set_buf(win, buf)
  else
    -- Open the split *with* the buffer already in it. Going via `:vsplit` would
    -- clone the current file into the new window and render it, then immediately
    -- replace it — one wasted repaint of whatever you were looking at.
    vim.api.nvim_open_win(buf, true, {
      win = 0,
      split = vim.o.splitright and 'right' or 'left',
    })
  end
  return buf
end

--------------------------------------------------------------------------------
-- Rendering
--------------------------------------------------------------------------------

--- Longest first: whatever has been sitting there the longest is what you've
--- most likely stopped noticing. Undated items sort last.
local function by_age(items)
  table.sort(items, function(a, b)
    local aa, ba = days_ago(a.date) or -1, days_ago(b.date) or -1
    if aa ~= ba then
      return aa > ba
    end
    return a.text < b.text
  end)
  return items
end

local function render_item(item, label)
  local age = days_ago(item.date)
  return ('- %s%s%s'):format(
    label and (label .. ': ') or '',
    item.text,
    age and ('  (%dd)'):format(age) or ''
  )
end

--------------------------------------------------------------------------------
-- Commands
--------------------------------------------------------------------------------

--- Notes under root, where the mappings mean something.
local function under_root(path)
  local root = uv.fs_realpath(config.root)
  return root ~= nil and vim.startswith(uv.fs_realpath(path) or path, root .. '/')
end

--- The 1:1 side panel: what to raise, what's outstanding both ways, then what
--- was said last time.
local function panel_lines(person)
  local path = people_path(person)
  local lists, entries = parse_person(lines_of(path))

  -- the newest entry that isn't today's: by the time the panel renders,
  -- `one_on_one` has already created today's, and "0d ago" tells you nothing
  local last
  for _, e in ipairs(entries) do
    if e.date ~= today() then
      last = e
      break
    end
  end
  local panel = { '# ' .. person }
  if last then
    local seen = days_ago(last.date)
    panel[#panel + 1] = ('_last 1:1 %s%s_'):format(
      last.date,
      seen and (', %dd ago'):format(seen) or ''
    )
  else
    panel[#panel + 1] = '_first 1:1_'
  end
  panel[#panel + 1] = ''

  local jumps = {}
  for _, key in ipairs(LISTS) do
    local items = by_age(lists[key])
    if #items > 0 then
      panel[#panel + 1] = ('## %s (%d)'):format(config.headings[key], #items)
      for _, item in ipairs(items) do
        panel[#panel + 1] = render_item(item)
        jumps[#panel] = { path = path, lnum = item.lnum }
      end
      panel[#panel + 1] = ''
    end
  end

  if last then
    panel[#panel + 1] = '## Last time — ' .. last.date
    for _, line in ipairs(last.lines) do
      panel[#panel + 1] = line
    end
  end

  return panel, jumps
end

--- The 1:1 itself: their file, at today's entry, with the panel beside it.
function M.one_on_one(person)
  person = person_key(person)
  if person == '' then
    vim.notify('team.nvim: who?', vim.log.levels.WARN)
    return
  end

  -- toggle off before doing any work: no point re-opening the file and adding a
  -- dated entry just to close the panel again
  local open = scratch_win('team://' .. person)
  if open then
    vim.api.nvim_win_close(open, false)
    return
  end

  local path = ensure_person_file(person)
  local buf = open_file(path)

  local lines, last = ensure_today(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
  -- a fresh entry gets an empty bullet to type into; an existing one is left
  -- exactly as you left it
  if vim.trim(lines[last]):match('^###') then
    table.insert(lines, last + 1, '- ')
    last = last + 1
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_win_set_cursor(0, { last, #lines[last] })

  scratch('team://' .. person, function()
    return panel_lines(person)
  end)
  vim.cmd('wincmd p')
end

--- Add to one of a person's lists.
function M.add(key)
  key = key or 'agenda'
  if not config.headings[key] or key == 'journal' then
    vim.notify(('team.nvim: no such list: %q'):format(key), vim.log.levels.ERROR)
    return
  end
  pick_person(config.headings[key] .. ' for: ', function(person)
    vim.ui.input({ prompt = config.headings[key] .. ': ' }, function(text)
      if not text or vim.trim(text) == '' then
        return
      end
      add_item(person, key, vim.trim(text))
      refresh_views()
    end)
  end)
end

--- Move the item under the cursor into today's 1:1 entry — raising something is
--- what takes it off the list, and the note is the record that you did.
function M.resolve()
  local path = vim.api.nvim_buf_get_name(0)
  if not under_root(path) then
    vim.notify('team.nvim: not a notes file', vim.log.levels.WARN)
    return
  end
  local lnum = vim.fn.line('.')
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local lists = parse_person(lines)

  local found, from
  for _, key in ipairs(LISTS) do
    for _, item in ipairs(lists[key]) do
      if item.lnum == lnum then
        found, from = item, key
      end
    end
  end
  if not found then
    vim.notify('team.nvim: no agenda item under the cursor', vim.log.levels.WARN)
    return
  end

  -- provenance is the point for the two waiting lists: "since when" is half of
  -- what you'd want to remember about it
  local note = ('- %s'):format(found.text)
  if from ~= 'agenda' and found.date then
    note = ('%s (%s since %s)'):format(note, config.headings[from]:lower(), found.date)
  end

  table.remove(lines, found.lnum)
  local last
  lines, last = ensure_today(lines)
  table.insert(lines, last + 1, note)

  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.api.nvim_win_set_cursor(0, { last + 1, #note })
  refresh_views()
end

--- The whole team on one screen: who you haven't sat down with lately, and
--- what's open with each of them, both directions.
local function team_lines()
  local rows = {}
  for _, person in ipairs(known_people()) do
    local path = people_path(person)
    local lists, entries = parse_person(lines_of(path))
    rows[#rows + 1] = {
      person = person,
      path = path,
      seen = entries[1] and days_ago(entries[1].date),
      lists = lists,
    }
  end
  -- longest since you last sat down together, first; never met beats any number
  -- of days
  table.sort(rows, function(a, b)
    if (a.seen == nil) ~= (b.seen == nil) then
      return a.seen == nil
    end
    if a.seen ~= b.seen then
      return a.seen > b.seen
    end
    return a.person < b.person
  end)

  local lines, jumps = { '# Team — ' .. today(), '' }, {}
  for _, row in ipairs(rows) do
    lines[#lines + 1] = ('## %s — %s'):format(
      row.person,
      row.seen and ('last 1:1 %dd ago'):format(row.seen) or 'no 1:1 yet'
    )
    jumps[#lines] = { path = row.path, lnum = 1 }
    for _, key in ipairs(LISTS) do
      for _, item in ipairs(by_age(row.lists[key])) do
        lines[#lines + 1] = render_item(item, key)
        jumps[#lines] = { path = row.path, lnum = item.lnum }
      end
    end
    lines[#lines + 1] = ''
  end
  if #rows == 0 then
    lines[#lines + 1] = '_nobody yet — :TeamAdd or :Team11 to start_'
  end
  return lines, jumps
end

function M.team()
  scratch('team://team', team_lines, true)
end

--- `<root>/standups/2026/09/03.md`
local function standup_path(date)
  return vim.fs.joinpath(
    config.root,
    config.standups_dir,
    date:sub(1, 4),
    date:sub(5, 6),
    date:sub(7, 8) .. '.md'
  )
end

--- The newest standup before `date`, or nil. Walks the tree rather than
--- stepping back a day: on a Monday the last one is Friday's, and a bank
--- holiday shouldn't leave you looking at an empty panel.
local function previous_standup(date)
  local dir = vim.fs.joinpath(config.root, config.standups_dir)
  if not uv.fs_stat(dir) then
    return nil
  end
  local best
  for name, type_ in vim.fs.dir(dir, { depth = 3 }) do
    local y, m, d = name:match('^(%d%d%d%d)/(%d%d)/(%d%d)%.md$')
    if type_ == 'file' and y then
      local found = y .. m .. d
      if found < date and (not best or found > best) then
        best = found
      end
    end
  end
  return best
end

local function standup_people()
  local skip = {}
  for _, name in ipairs(config.standup_exclude) do
    skip[person_key(name)] = true
  end
  return vim.tbl_filter(function(person)
    return not skip[person]
  end, known_people())
end

--- Left alone if it already exists, so revisiting today's standup never
--- rewrites what you've typed — which does mean somebody added to the team
--- today won't appear until tomorrow.
---@return string path, boolean created
local function ensure_standup_file(date)
  local path = standup_path(date)
  if uv.fs_stat(path) then
    return path, false
  end
  local lines = { '# ' .. date, '' }
  for _, person in ipairs(standup_people()) do
    vim.list_extend(lines, { '## ' .. person, '' })
    for _, section in ipairs(config.standup_sections) do
      vim.list_extend(lines, { '### ' .. section, '', '' })
    end
  end
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(lines, path)
  return path, true
end

--- The previous standup, verbatim, for the read-only panel. Its own date
--- heading is replaced so two standups side by side can't be confused.
local function standup_panel(date)
  local path = standup_path(date)
  local source = lines_of(path)
  local lines, jumps = { '# Last standup — ' .. date }, {}
  local from = source[1] and source[1]:match('^#%s') and 2 or 1
  for i = from, #source do
    lines[#lines + 1] = source[i]
    jumps[#lines] = { path = path, lnum = i }
  end
  return lines, jumps
end

--- Today's standup, open for writing, with the last one beside it.
function M.standup()
  local name = 'team://standup'
  local open = scratch_win(name)
  if open then
    vim.api.nvim_win_close(open, false)
    return
  end

  local date = today()
  local path, created = ensure_standup_file(date)
  local buf = open_file(path)
  if created then
    -- start under the first person's first section, where you'd type anyway
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    for i, line in ipairs(lines) do
      if line:match('^###%s') then
        vim.api.nvim_win_set_cursor(0, { math.min(i + 1, #lines), 0 })
        break
      end
    end
  end

  local prev = previous_standup(date)
  if not prev then
    return
  end
  scratch(name, function()
    return standup_panel(prev)
  end)
  vim.cmd('wincmd p')
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

function M.setup(opts)
  opts = opts or {}
  config = vim.tbl_deep_extend('force', config, opts)
  for _, key in ipairs({ 'standup_sections', 'standup_exclude' }) do
    config[key] = opts[key] or config[key]
  end
  config.root = vim.fn.expand(config.root)

  local function complete(lead)
    return vim.tbl_filter(function(name)
      return vim.startswith(name, lead:lower())
    end, known_people())
  end

  local cmd = vim.api.nvim_create_user_command
  cmd('Team11', function(a)
    if a.args ~= '' then
      return M.one_on_one(a.args)
    end
    pick_person('1:1 with: ', M.one_on_one)
  end, { nargs = '?', complete = complete })
  cmd('TeamAdd', function(a)
    M.add(a.args ~= '' and a.args or nil)
  end, {
    nargs = '?',
    complete = function(lead)
      return vim.tbl_filter(function(key)
        return vim.startswith(key, lead:lower())
      end, LISTS)
    end,
  })
  cmd('Team', M.team, {})
  cmd('TeamStandup', M.standup, {})
  cmd('TeamResolve', M.resolve, {})

  vim.keymap.set('n', '<leader>tt', M.team, { desc = 'Team overview' })
  vim.keymap.set('n', '<leader>ts', M.standup, { desc = 'Standup' })
  vim.keymap.set('n', '<leader>t1', '<cmd>Team11<CR>', { desc = '1:1' })
  vim.keymap.set('n', '<leader>tx', M.resolve, { desc = "Move item into today's entry" })
  for key, map in pairs({ agenda = 'ta', waiting = 'tw', owe = 'to' }) do
    vim.keymap.set('n', '<leader>' .. map, function()
      M.add(key)
    end, { desc = 'Add to ' .. config.headings[key] })
  end

  local group = vim.api.nvim_create_augroup('team.nvim', { clear = true })

  -- keep open views in step with the notes as you write them
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = group,
    pattern = '*.md',
    callback = function(ev)
      if under_root(vim.api.nvim_buf_get_name(ev.buf)) then
        refresh_views()
      end
    end,
  })

  define_highlights()
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = define_highlights, -- `highlight clear` wipes them on every reload
  })

end

return M
