-- Dockside colorscheme for Neovim
-- Built on the Circadia 2.1 spec (https://github.com/tanmaymanojgandhi/circadia/tree/main/spec)
-- License: MIT
--
-- Mode is chosen with `vim.g.dockside_mode`:
--   'auto' (default)  follow 'background': light_parchment or `vim.g.dockside_dark`
--   'light_parchment' | 'dark_ember' | 'dark_plum' | 'dark_forest'
-- `vim.g.dockside_dark` is the dark mode used by 'auto' (default 'dark_ember')

local palettes = {
  light_parchment = {
    background = "light",
    bg_canvas = "#f7f4ec",
    bg_surface = "#efebe2",
    bg_element = "#e5e0d5",
    border = "#d2cbbf",
    text_primary = "#28323a",
    text_muted = "#394652",
    text_faint = "#3e4750",
    accent = "#003fa0",
    h1 = "#0d2a46",
    h2 = "#0d2f50",
    h3 = "#0e355b",
    h4 = "#0f3a66",
    h5 = "#134073",
    h6 = "#15477e",
    keyword = "#003fa0",
    type = "#763200",
    func = "#781c78",
    property = "#4b1fa3",
    variable = "#364450",
    string = "#015228",
    number = "#014e55",
    tag = "#003fa0",
    comment = "#4c453c",
    -- the spec reserves saturated red for errors only
    error = "#b3261e",
  },
  dark_ember = {
    background = "dark",
    bg_canvas = "#17130f",
    bg_surface = "#1e1a15",
    bg_element = "#29241e",
    border = "#3b342b",
    text_primary = "#cbc9c4",
    text_muted = "#bdbab3",
    text_faint = "#b8b4ac",
    accent = "#d6b078",
    h1 = "#d4d3cf",
    h2 = "#cecdc9",
    h3 = "#c8c7c3",
    h4 = "#c2c1bd",
    h5 = "#bcbbb7",
    h6 = "#b6b5b1",
    keyword = "#83bfd5",
    type = "#dfbb87",
    func = "#c3abe0",
    property = "#ddabc2",
    variable = "#cbc9c4",
    string = "#a9c98e",
    number = "#e0b27c",
    tag = "#83bfd5",
    comment = "#bab6ae",
    error = "#e06c75",
  },
  dark_plum = {
    background = "dark",
    bg_canvas = "#140e12",
    bg_surface = "#1b1419",
    bg_element = "#261e23",
    border = "#3d3039",
    text_primary = "#cbc9c4",
    text_muted = "#bdbab3",
    text_faint = "#b8b4ac",
    accent = "#b6a3d1",
    h1 = "#d4d3cf",
    h2 = "#cecdc9",
    h3 = "#c8c7c3",
    h4 = "#c2c1bd",
    h5 = "#bcbbb7",
    h6 = "#b6b5b1",
    keyword = "#83bfd5",
    type = "#dfbb87",
    func = "#c3abe0",
    property = "#ddabc2",
    variable = "#cbc9c4",
    string = "#a9c98e",
    number = "#e0b27c",
    tag = "#83bfd5",
    comment = "#bab6ae",
    error = "#e06c75",
  },
  dark_forest = {
    background = "dark",
    bg_canvas = "#131714",
    bg_surface = "#1a1e1b",
    bg_element = "#242a25",
    border = "#353c36",
    text_primary = "#cbc9c4",
    text_muted = "#bdbab3",
    text_faint = "#b8b4ac",
    accent = "#a5c3a4",
    h1 = "#d4d3cf",
    h2 = "#cecdc9",
    h3 = "#c8c7c3",
    h4 = "#c2c1bd",
    h5 = "#bcbbb7",
    h6 = "#b6b5b1",
    keyword = "#83bfd5",
    type = "#dfbb87",
    func = "#c3abe0",
    property = "#ddabc2",
    variable = "#cbc9c4",
    string = "#a9c98e",
    number = "#e0b27c",
    tag = "#83bfd5",
    comment = "#bab6ae",
    error = "#e06c75",
  },
}

local function blend(fg, bg, weight)
  local channels = {}
  for i = 2, 6, 2 do
    local f = tonumber(fg:sub(i, i + 1), 16)
    local b = tonumber(bg:sub(i, i + 1), 16)
    channels[#channels + 1] = math.floor(b + (f - b) * weight + 0.5)
  end
  return string.format("#%02x%02x%02x", unpack(channels))
end

local function resolve_mode()
  local mode = vim.g.dockside_mode or "auto"
  if mode == "auto" then
    if vim.o.background == "light" then
      return "light_parchment"
    end
    mode = vim.g.dockside_dark or "dark_ember"
  end
  if not palettes[mode] then
    vim.notify("dockside: unknown mode '" .. mode .. "', using dark_ember", vim.log.levels.WARN)
    return "dark_ember"
  end
  return mode
end

local function with_derived(p)
  local c = vim.deepcopy(p)
  local light = c.background == "light"
  c.none = "NONE"
  -- bg_element sits too close to the canvas to mark a selection
  c.sel = blend(c.accent, c.bg_canvas, 0.30)
  c.sel_dim = blend(c.accent, c.bg_canvas, light and 0.10 or 0.15)
  c.diff_add = blend(c.string, c.bg_canvas, light and 0.14 or 0.18)
  c.diff_del = blend(c.error, c.bg_canvas, light and 0.14 or 0.18)
  c.diff_change = blend(c.keyword, c.bg_canvas, light and 0.10 or 0.14)
  c.diff_text = blend(c.keyword, c.bg_canvas, light and 0.24 or 0.30)
  c.warn = light and c.type or c.number
  return c
end

local function get_highlight_groups(c)
  return {
    -- NEOVIM EDITOR / DEFAULTS
    Normal = { fg = c.text_primary, bg = c.bg_canvas },
    NormalNC = { fg = c.none, bg = c.none },
    NormalFloat = { fg = c.text_primary, bg = c.bg_surface },
    FloatBorder = { fg = c.border, bg = c.bg_surface },
    FloatTitle = { fg = c.accent, bg = c.bg_surface, bold = true },

    ColorColumn = { bg = c.bg_surface },
    Conceal = { fg = c.text_faint },
    Cursor = { fg = c.bg_canvas, bg = c.accent },
    CursorIM = { fg = c.bg_canvas, bg = c.accent },
    CursorColumn = { bg = c.bg_element },
    CursorLine = { bg = c.bg_element },
    CursorLineNr = { fg = c.accent, bold = true },
    TermCursor = { fg = c.bg_canvas, bg = c.accent },
    Directory = { fg = c.keyword },
    EndOfBuffer = { fg = c.border },
    FoldColumn = { fg = c.text_faint },
    Folded = { fg = c.text_muted, bg = c.bg_surface },
    Search = { fg = c.bg_canvas, bg = c.accent },
    IncSearch = { fg = c.bg_canvas, bg = c.number, bold = true },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = c.bg_canvas, bg = c.error },
    LineNr = { fg = c.text_faint },
    LineNrAbove = { link = "LineNr" },
    LineNrBelow = { link = "LineNr" },
    MatchParen = { fg = c.accent, bold = true, underline = true },
    Pmenu = { fg = c.text_primary, bg = c.bg_element },
    PmenuSel = { fg = c.text_primary, bg = c.sel, bold = true },
    PmenuKind = { fg = c.type, bg = c.bg_element },
    PmenuKindSel = { fg = c.type, bg = c.sel, bold = true },
    PmenuExtra = { fg = c.text_muted, bg = c.bg_element },
    PmenuExtraSel = { fg = c.text_muted, bg = c.sel },
    PmenuMatch = { fg = c.accent, bg = c.bg_element, bold = true },
    PmenuMatchSel = { fg = c.accent, bg = c.sel, bold = true },
    PmenuSbar = { bg = c.bg_surface },
    PmenuThumb = { bg = c.accent },
    PmenuBorder = { fg = c.border, bg = c.bg_element },
    SignColumn = { fg = c.text_faint },
    StatusLine = { fg = c.text_muted, bg = c.bg_surface },
    StatusLineNC = { fg = c.text_faint, bg = c.bg_surface },
    StatusLineModeInactive = { fg = c.text_faint, bg = c.bg_surface },
    TabLine = { fg = c.text_muted, bg = c.bg_surface },
    TabLineSel = { fg = c.text_primary, bg = c.bg_canvas, bold = true },
    TabLineFill = { bg = c.bg_surface },
    VertSplit = { fg = c.border },
    WinSeparator = { fg = c.border },
    WinBar = { fg = c.text_muted, bg = c.none },
    WinBarNC = { fg = c.text_faint, bg = c.none },
    Visual = { bg = c.sel },
    VisualNOS = { bg = c.sel },
    Whitespace = { fg = c.border },
    NonText = { fg = c.text_faint },
    SpecialKey = { fg = c.text_faint },
    WildMenu = { link = "PmenuSel" },
    QuickFixLine = { bg = c.sel_dim, bold = true },
    Title = { fg = c.h1, bold = true },

    -- MESSAGES
    ErrorMsg = { fg = c.error },
    MoreMsg = { fg = c.string, bold = true },
    ModeMsg = { fg = c.accent, bold = true },
    Question = { fg = c.string },
    WarningMsg = { fg = c.warn },

    -- DIFF HIGHLIGHTING
    DiffAdd = { bg = c.diff_add },
    DiffChange = { bg = c.diff_change },
    DiffDelete = { fg = c.error, bg = c.diff_del },
    DiffText = { bg = c.diff_text },
    diffAdded = { fg = c.string },
    diffChanged = { fg = c.keyword },
    diffRemoved = { fg = c.error },
    Added = { fg = c.string },
    Changed = { fg = c.keyword },
    Removed = { fg = c.error },

    -- GENERAL SYNTAX
    Bold = { bold = true },
    Italic = { italic = true },
    Comment = { fg = c.comment, italic = true },
    Constant = { fg = c.number },
    String = { fg = c.string },
    Character = { fg = c.string },
    Number = { fg = c.number },
    Boolean = { fg = c.number },
    Float = { fg = c.number },
    Identifier = { fg = c.variable },
    Function = { fg = c.func },
    Statement = { fg = c.keyword },
    Conditional = { fg = c.keyword },
    Repeat = { fg = c.keyword },
    Label = { fg = c.keyword },
    Operator = { fg = c.text_muted },
    Keyword = { fg = c.keyword },
    Exception = { fg = c.keyword },
    PreProc = { fg = c.keyword },
    Include = { fg = c.keyword },
    Define = { fg = c.keyword },
    Macro = { fg = c.func },
    PreCondit = { fg = c.keyword },
    Type = { fg = c.type },
    StorageClass = { fg = c.keyword },
    Structure = { fg = c.type },
    Typedef = { fg = c.type },
    Special = { fg = c.property },
    SpecialChar = { fg = c.number },
    Tag = { fg = c.tag },
    Delimiter = { fg = c.text_muted },
    SpecialComment = { fg = c.comment, bold = true },
    Debug = { fg = c.error },
    Underlined = { fg = c.accent, underline = true },
    Ignore = { fg = c.text_faint },
    Error = { fg = c.error, bold = true },
    Todo = { fg = c.bg_canvas, bg = c.accent, bold = true },
    SpellBad = { sp = c.error, undercurl = true },
    SpellCap = { sp = c.warn, undercurl = true },
    SpellLocal = { sp = c.keyword, undercurl = true },
    SpellRare = { sp = c.func, undercurl = true },

    -- DIAGNOSTICS
    DiagnosticError = { fg = c.error },
    DiagnosticWarn = { fg = c.warn },
    DiagnosticInfo = { fg = c.keyword },
    DiagnosticHint = { fg = c.func },
    DiagnosticOk = { fg = c.string },
    DiagnosticUnderlineError = { sp = c.error, undercurl = true },
    DiagnosticUnderlineWarn = { sp = c.warn, undercurl = true },
    DiagnosticUnderlineInfo = { sp = c.keyword, undercurl = true },
    DiagnosticUnderlineHint = { sp = c.func, undercurl = true },
    DiagnosticUnderlineOk = { sp = c.string, undercurl = true },
    DiagnosticUnnecessary = { fg = c.text_faint },
    DiagnosticDeprecated = { strikethrough = true },

    -- LSP
    LspReferenceText = { bg = c.bg_element },
    LspReferenceRead = { bg = c.bg_element },
    LspReferenceWrite = { bg = c.bg_element, underline = true },
    LspSignatureActiveParameter = { fg = c.accent, bold = true, underline = true },
    LspCodeLens = { fg = c.text_faint },
    LspInlayHint = { fg = c.text_faint, bg = c.bg_surface },

    -- MARKDOWN
    markdownH1 = { fg = c.h1, bold = true },
    markdownH2 = { fg = c.h2, bold = true },
    markdownH3 = { fg = c.h3, bold = true },
    markdownH4 = { fg = c.h4 },
    markdownH5 = { fg = c.h5 },
    markdownH6 = { fg = c.h6 },
    markdownCode = { fg = c.func, bg = c.bg_element },
    markdownCodeBlock = { fg = c.func },
    markdownBlockquote = { fg = c.text_muted },
    markdownLinkText = { fg = c.accent, underline = true },
    markdownUrl = { fg = c.accent, underline = true },

    -- TEAM.NVIM
    TeamOwner = { fg = c.func },
    TeamTag = { fg = c.property },
    TeamDue = { fg = c.warn },
    TeamOverdue = { fg = c.error, bold = true },

    -- TREESITTER
    ["@comment"] = { link = "Comment" },
    ["@comment.documentation"] = { link = "Comment" },
    ["@comment.todo"] = { link = "Todo" },
    ["@comment.note"] = { fg = c.bg_canvas, bg = c.keyword, bold = true },
    ["@comment.warning"] = { fg = c.bg_canvas, bg = c.warn, bold = true },
    ["@comment.error"] = { fg = c.bg_canvas, bg = c.error, bold = true },
    ["@error"] = { fg = c.error },
    ["@operator"] = { link = "Operator" },
    ["@punctuation"] = { fg = c.text_muted },
    ["@punctuation.delimiter"] = { fg = c.text_muted },
    ["@punctuation.bracket"] = { fg = c.text_muted },
    ["@punctuation.special"] = { fg = c.keyword },

    ["@string"] = { link = "String" },
    ["@string.documentation"] = { fg = c.string },
    ["@string.regexp"] = { fg = c.string, bold = true },
    ["@string.escape"] = { fg = c.number, bold = true },
    ["@string.special"] = { fg = c.number },
    ["@string.special.symbol"] = { fg = c.property },
    ["@string.special.url"] = { fg = c.accent, underline = true },
    ["@character"] = { link = "Character" },
    ["@character.special"] = { fg = c.number },
    ["@boolean"] = { link = "Boolean" },
    ["@number"] = { link = "Number" },
    ["@number.float"] = { link = "Float" },
    ["@constant"] = { fg = c.number },
    ["@constant.builtin"] = { fg = c.number, bold = true },
    ["@constant.macro"] = { fg = c.number },

    ["@function"] = { fg = c.func },
    ["@function.builtin"] = { fg = c.func },
    ["@function.call"] = { fg = c.func },
    ["@function.macro"] = { fg = c.func },
    ["@function.method"] = { fg = c.func },
    ["@function.method.call"] = { fg = c.func },
    ["@constructor"] = { fg = c.type },

    ["@keyword"] = { link = "Keyword" },
    ["@keyword.function"] = { link = "Keyword" },
    ["@keyword.operator"] = { link = "Keyword" },
    ["@keyword.return"] = { link = "Keyword" },
    ["@keyword.conditional"] = { link = "Conditional" },
    ["@keyword.repeat"] = { link = "Repeat" },
    ["@keyword.import"] = { link = "Include" },
    ["@keyword.exception"] = { link = "Exception" },
    ["@keyword.storage"] = { link = "StorageClass" },
    ["@keyword.modifier"] = { link = "StorageClass" },
    ["@keyword.type"] = { link = "Keyword" },
    ["@keyword.directive"] = { fg = c.keyword },
    ["@keyword.debug"] = { fg = c.error },
    ["@label"] = { link = "Label" },

    ["@type"] = { link = "Type" },
    ["@type.builtin"] = { fg = c.type },
    ["@type.definition"] = { link = "Type" },
    ["@attribute"] = { fg = c.property },
    ["@property"] = { fg = c.property },
    ["@variable.member"] = { fg = c.property },

    ["@variable"] = { fg = c.variable },
    ["@variable.builtin"] = { fg = c.variable },
    ["@variable.parameter"] = { fg = c.variable },
    ["@module"] = { fg = c.type },
    ["@module.builtin"] = { fg = c.type },

    ["@tag"] = { fg = c.tag },
    ["@tag.attribute"] = { fg = c.property },
    ["@tag.delimiter"] = { fg = c.text_muted },

    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.underline"] = { underline = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.heading"] = { fg = c.h1, bold = true },
    ["@markup.heading.1"] = { fg = c.h1, bold = true },
    ["@markup.heading.2"] = { fg = c.h2, bold = true },
    ["@markup.heading.3"] = { fg = c.h3, bold = true },
    ["@markup.heading.4"] = { fg = c.h4 },
    ["@markup.heading.5"] = { fg = c.h5 },
    ["@markup.heading.6"] = { fg = c.h6 },
    ["@markup.quote"] = { fg = c.text_muted },
    ["@markup.raw"] = { fg = c.func, bg = c.bg_element },
    ["@markup.raw.block"] = { fg = c.func },
    ["@markup.link"] = { fg = c.accent },
    ["@markup.link.label"] = { fg = c.accent },
    ["@markup.link.url"] = { fg = c.accent, underline = true },
    ["@markup.list"] = { fg = c.keyword },
    ["@markup.list.checked"] = { fg = c.string },
    ["@markup.list.unchecked"] = { fg = c.text_muted },
    ["@markup.math"] = { fg = c.number },
    ["@diff.plus"] = { link = "Added" },
    ["@diff.minus"] = { link = "Removed" },
    ["@diff.delta"] = { link = "Changed" },

    -- LSP SEMANTIC TOKENS
    ["@lsp.type.class"] = { link = "@type" },
    ["@lsp.type.comment"] = { link = "@comment" },
    ["@lsp.type.enum"] = { link = "@type" },
    ["@lsp.type.enumMember"] = { link = "@constant" },
    ["@lsp.type.function"] = { link = "@function" },
    ["@lsp.type.interface"] = { link = "@type" },
    ["@lsp.type.keyword"] = { link = "@keyword" },
    ["@lsp.type.method"] = { link = "@function.method" },
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.type.struct"] = { link = "@type" },
    ["@lsp.type.typeParameter"] = { link = "@type" },
    ["@lsp.type.variable"] = {},
    ["@lsp.typemod.function.defaultLibrary"] = { link = "@function.builtin" },
    ["@lsp.typemod.method.defaultLibrary"] = { link = "@function.builtin" },
    ["@lsp.typemod.variable.defaultLibrary"] = { link = "@variable.builtin" },

    -- GIT SIGNS
    GitSignsAdd = { fg = c.string },
    GitSignsChange = { fg = c.keyword },
    GitSignsDelete = { fg = c.error },

    -- TELESCOPE
    TelescopeBorder = { link = "FloatBorder" },
    TelescopeMatching = { fg = c.accent, bold = true },
    TelescopePromptPrefix = { fg = c.accent },
    TelescopeSelection = { fg = c.text_primary, bg = c.sel, bold = true },
    TelescopeSelectionCaret = { fg = c.accent, bg = c.sel },

    -- MINI.NVIM
    MiniCompletionActiveParameter = { fg = c.accent, bold = true, underline = true },
    MiniCursorword = { bg = c.bg_element },
    MiniCursorwordCurrent = { bg = c.bg_element },
    MiniTrailspace = { bg = c.error },
    MiniSurround = { fg = c.bg_canvas, bg = c.accent },

    MiniHipatternsFixme = { fg = c.bg_canvas, bg = c.error, bold = true },
    MiniHipatternsHack = { fg = c.bg_canvas, bg = c.warn, bold = true },
    MiniHipatternsTodo = { fg = c.bg_canvas, bg = c.accent, bold = true },
    MiniHipatternsNote = { fg = c.bg_canvas, bg = c.keyword, bold = true },

    MiniIconsAzure = { fg = c.keyword },
    MiniIconsBlue = { fg = c.keyword },
    MiniIconsCyan = { fg = c.number },
    MiniIconsGreen = { fg = c.string },
    MiniIconsGrey = { fg = c.text_muted },
    MiniIconsOrange = { fg = c.number },
    MiniIconsPurple = { fg = c.func },
    MiniIconsRed = { fg = c.error },
    MiniIconsYellow = { fg = c.type },

    MiniPickNormal = { fg = c.text_primary, bg = c.bg_surface },
    MiniPickBorder = { fg = c.border, bg = c.bg_surface },
    MiniPickBorderBusy = { fg = c.warn, bg = c.bg_surface },
    MiniPickBorderText = { fg = c.accent, bg = c.bg_surface, bold = true },
    MiniPickCursor = { blend = 100, nocombine = true },
    MiniPickHeader = { fg = c.h2, bg = c.bg_surface, bold = true },
    MiniPickIconDirectory = { fg = c.keyword },
    MiniPickIconFile = { fg = c.text_muted },
    MiniPickMatchCurrent = { fg = c.text_primary, bg = c.sel, bold = true },
    MiniPickMatchMarked = { fg = c.func, bg = c.sel_dim, bold = true },
    MiniPickMatchRanges = { fg = c.accent, bold = true },
    MiniPickPrompt = { fg = c.text_primary, bg = c.bg_surface },
    MiniPickPromptCaret = { fg = c.accent, bg = c.bg_surface },
    MiniPickPromptPrefix = { fg = c.accent, bg = c.bg_surface },
    MiniPickPreviewLine = { bg = c.sel },
    MiniPickPreviewRegion = { bg = c.sel },

    MiniStatuslineModeNormal = { fg = c.bg_canvas, bg = c.keyword, bold = true },
    MiniStatuslineModeInsert = { fg = c.bg_canvas, bg = c.string, bold = true },
    MiniStatuslineModeVisual = { fg = c.bg_canvas, bg = c.func, bold = true },
    MiniStatuslineModeReplace = { fg = c.bg_canvas, bg = c.error, bold = true },
    MiniStatuslineModeCommand = { fg = c.bg_canvas, bg = c.type, bold = true },
    MiniStatuslineModeOther = { fg = c.bg_canvas, bg = c.number, bold = true },

    -- OIL
    OilDir = { fg = c.keyword, bold = true },
    OilFile = { fg = c.text_primary },
    OilLink = { fg = c.property },
    OilHidden = { fg = c.text_faint },

    -- HEALTH
    healthError = { fg = c.error },
    healthSuccess = { fg = c.string },
    healthWarning = { fg = c.warn },
  }
end

-- ANSI slots follow the spec's terminal matrix
local function terminal_colors(c)
  if c.background == "light" then
    return {
      c.bg_element, c.type, c.string, c.type, c.keyword, c.func, c.number, c.text_primary,
      c.text_faint, c.type, c.string, c.type, c.keyword, c.property, c.number, c.text_primary,
    }
  end
  return {
    c.bg_canvas, c.h4, c.string, c.number, c.keyword, c.func, c.keyword, c.text_primary,
    c.text_faint, c.h3, c.string, c.h1, c.keyword, c.property, c.keyword, c.text_primary,
  }
end

local function setup()
  vim.cmd "highlight clear"
  if vim.fn.exists "syntax_on" then
    vim.cmd "syntax reset"
  end

  local c = with_derived(palettes[resolve_mode()])
  -- Neovim disables a colorscheme that resets 'background' while reloading
  -- for a 'background' change, so correct it after the load finishes
  if vim.o.background ~= c.background then
    vim.schedule(function()
      vim.o.background = c.background
    end)
  end
  vim.o.termguicolors = true
  vim.g.colors_name = "dockside"

  for group, attrs in pairs(get_highlight_groups(c)) do
    vim.api.nvim_set_hl(0, group, attrs)
  end

  for i, color in ipairs(terminal_colors(c)) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end
end

setup()
