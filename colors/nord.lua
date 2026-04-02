-- Nord colorscheme for Neovim
-- Based on Nord (https://www.nordtheme.com/) palette
-- Enhanced with improvements from https://github.com/gbprod/nord.nvim
-- License: MIT

local palette = {
  -- Nord colors (Polar Night, Snow Storm, Frost, Aurora)
  -- Polar Night
  nord0 = "#2E3440", -- origin - darkest background
  nord1 = "#3B4252", -- bright background
  nord2 = "#434C5E", -- brighter background
  nord3 = "#4C566A", -- brightest background
  nord3_bright = "#616E88", -- brightened for comments/subtle elements

  -- Snow Storm
  nord4 = "#D8DEE9", -- origin - main foreground
  nord5 = "#E5E9F0", -- brighter foreground
  nord6 = "#ECEFF4", -- brightest foreground

  -- Frost
  nord7 = "#8FBCBB",  -- polar_water - cyan/teal
  nord8 = "#88C0D0",  -- ice - cyan
  nord9 = "#81A1C1",  -- artic_water - blue
  nord10 = "#5E81AC", -- artic_ocean - deeper blue

  -- Aurora
  nord11 = "#BF616A", -- red
  nord12 = "#D08770", -- orange
  nord13 = "#EBCB8B", -- yellow
  nord14 = "#A3BE8C", -- green
  nord15 = "#B48EAD", -- purple
}

local function make_diff(color)
  return { fg = color, bg = palette.nord1 }
end

local function darken(color, amount)
  return vim.fn.synIDattr(vim.fn.hlID("Normal"), "bg")
end

local function get_highlight_groups()
  local c = palette

  return {
    -- NEOVIM EDITOR / DEFAULTS
    Normal = { fg = c.nord4, bg = c.nord0 },
    NormalNC = { fg = "NONE", bg = "NONE" },
    NormalFloat = { fg = c.nord4, bg = c.nord0 },
    FloatBorder = { fg = c.nord3, bg = c.nord0 },
    FloatTitle = { fg = c.nord8, bg = c.nord1, bold = true },

    ColorColumn = { bg = c.nord1 },
    Conceal = { fg = "NONE", bg = "NONE" },
    Cursor = { fg = c.nord0, bg = c.nord4, reverse = true },
    CursorIM = { fg = c.nord5, bg = "NONE", reverse = true },
    CursorColumn = { bg = c.nord1 },
    CursorLine = { bg = c.nord1, blend = 0 },
    CursorLineNr = { fg = c.nord4, bold = true },
    TermCursor = { fg = c.nord0, bg = c.nord4 },
    TermCursorNC = { fg = c.nord0, bg = c.nord2 },
    Directory = { fg = c.nord8 },
    EndOfBuffer = { fg = c.nord1 },
    FoldColumn = { fg = c.nord3, bg = c.nord0 },
    Folded = { fg = c.nord6, bg = c.nord1 },
    IncSearch = { fg = c.nord6, bg = c.nord10, underline = true },
    CurSearch = { fg = c.nord6, bg = c.nord10, underline = true },
    Substitute = { fg = c.nord4, bg = c.nord14 },
    LineNr = { fg = c.nord3 },
    MatchParen = { bg = c.nord3, bold = true },
    MatchWord = { fg = "NONE", bg = c.nord3 },
    MatchWordCur = { fg = "NONE", bg = "NONE" },
    MatchParenCur = { fg = "NONE", bg = "NONE" },
    Pmenu = { fg = c.nord4, bg = c.nord2 },
    PmenuSel = { fg = c.nord8, bg = c.nord3 },
    PmenuSbar = { fg = "NONE", bg = c.nord2 },
    PmenuThumb = { fg = "NONE", bg = c.nord3 },
    Search = { fg = c.nord8, bg = "NONE", reverse = true },
    SignColumn = { fg = c.nord1, bg = c.nord0 },
    StatusLine = { fg = c.nord8, bg = c.nord2 },
    StatusLineNC = { fg = c.nord4, bg = c.nord3 },
    StatusLineTerm = { fg = c.nord8, bg = c.nord2 },
    StatusLineTermNC = { fg = c.nord4, bg = c.nord3 },
    TabLine = { fg = c.nord4, bg = c.nord1 },
    TabLineSel = { fg = c.nord8, bg = c.nord3 },
    TabLineFill = { fg = c.nord4, bg = c.nord1 },
    VertSplit = { fg = c.nord2, bg = c.nord0 },
    WinBar = { bg = c.nord0 },
    WinBarNC = { bg = c.nord0 },
    WinSeparator = { fg = c.nord2, bg = c.nord0 },
    WinSeparatorNC = { fg = c.nord2, bg = c.nord0 },
    Visual = { fg = "NONE", bg = c.nord2 },
    VisualNOS = { fg = "NONE", bg = c.nord2 },
    Whitespace = { fg = c.nord2 },
    WildMenu = { fg = c.nord8, bg = c.nord1 },
    QuickFixLine = { fg = "NONE", bg = c.nord3, reverse = true },

    -- MESSAGES
    ErrorMsg = { fg = c.nord0, bg = c.nord11 },
    MoreMsg = { fg = c.nord8 },
    ModeMsg = { fg = c.nord4 },
    MsgArea = {},
    MsgSeparator = {},
    Question = { fg = c.nord4 },
    WarningMsg = { fg = c.nord0, bg = c.nord13 },

    -- DIFF HIGHLIGHTING
    DiffAdd = make_diff(c.nord14),
    DiffChange = make_diff(c.nord13),
    DiffDelete = make_diff(c.nord11),
    DiffText = { fg = c.nord9, bg = c.nord3 },
    diffAdded = { link = "DiffAdd" },
    diffChanged = { link = "DiffChange" },
    diffRemoved = { link = "DiffDelete" },
    Added = { link = "DiffAdd" },
    Changed = { link = "DiffChange" },
    Removed = { link = "DiffDelete" },

    -- GENERAL SYNTAX
    Bold = { bold = true },
    Boolean = { fg = c.nord9 },
    Character = { fg = c.nord14 },
    Comment = { fg = c.nord3_bright, italic = true },
    Conditional = { fg = c.nord9 },
    Constant = { fg = c.nord4 },
    Define = { fg = c.nord9 },
    Debug = { fg = c.nord4 },
    Delimiter = { fg = c.nord6 },
    Error = { fg = c.nord4, bg = c.nord11, bold = true },
    Exception = { fg = c.nord9 },
    Float = { fg = c.nord15 },
    Function = { fg = c.nord8 },
    Identifier = { fg = c.nord4 },
    Italic = { italic = true },
    Include = { fg = c.nord9 },
    Keyword = { fg = c.nord9 },
    Label = { fg = c.nord9 },
    Macro = { link = "Define" },
    NonText = { fg = c.nord2 },
    Number = { fg = c.nord15 },
    Operator = { fg = c.nord9 },
    PreCondit = { link = "PreProc" },
    PreProc = { fg = c.nord9 },
    Repeat = { fg = c.nord9 },
    Special = { fg = c.nord4 },
    SpecialKey = { fg = c.nord3 },
    SpecialComment = { fg = c.nord8 },
    SpecialChar = { fg = c.nord13 },
    SpellBad = { sp = c.nord11, undercurl = true },
    SpellCap = { sp = c.nord13, undercurl = true },
    SpellLocal = { sp = c.nord5, undercurl = true },
    SpellRare = { fg = c.nord6, bg = c.nord0, sp = c.nord6, undercurl = true },
    Statement = { fg = c.nord9 },
    StorageClass = { fg = c.nord9 },
    String = { fg = c.nord14 },
    Structure = { fg = c.nord9 },
    Tag = { fg = c.nord4 },
    Title = { fg = c.nord4, bold = true },
    Todo = { fg = c.nord13, bold = true },
    Type = { fg = c.nord9 },
    Typedef = { fg = c.nord9 },
    Underlined = { underline = true },

    -- ANNOTATIONS & VARIABLES
    Annotation = { fg = c.nord12 },
    Variable = { fg = c.nord4 },

    -- DIAGNOSTICS
    DiagnosticError = { fg = c.nord11 },
    DiagnosticWarn = { fg = c.nord13 },
    DiagnosticInfo = { fg = c.nord8 },
    DiagnosticHint = { fg = c.nord10 },
    DiagnosticOk = { fg = c.nord14 },
    DiagnosticVirtualTextError = { bg = nord1, fg = c.nord11 },
    DiagnosticVirtualTextWarn = { bg = nord1, fg = c.nord13 },
    DiagnosticVirtualTextInfo = { bg = nord1, fg = c.nord8 },
    DiagnosticVirtualTextHint = { bg = nord1, fg = c.nord10 },
    DiagnosticUnderlineError = { sp = c.nord11, undercurl = true },
    DiagnosticUnderlineWarn = { sp = c.nord13, undercurl = true },
    DiagnosticUnderlineInfo = { sp = c.nord8, undercurl = true },
    DiagnosticUnderlineHint = { sp = c.nord10, undercurl = true },
    DiagnosticUnderlineOk = { sp = c.nord14, undercurl = true },

    -- LSP
    LspReferenceText = { bg = c.nord3 },
    LspReferenceRead = { bg = c.nord3 },
    LspReferenceWrite = { bg = c.nord3 },
    LspSignatureActiveParameter = { fg = c.nord8, underline = true, bold = true },
    LspCodeLens = { fg = c.nord3 },
    LspInlayHint = { fg = c.nord3 },

    -- LSP TROUBLE
    TroubleText = { fg = c.nord4 },
    TroubleCount = { fg = c.nord8, bg = c.nord3 },
    TroubleNormal = { fg = c.nord4, bg = "NONE" },
    TroubleIndent = { fg = c.nord3_bright, bg = "NONE" },
    TroubleLocation = { fg = c.nord3_bright, bg = "NONE" },

    -- MARKDOWN
    htmlH1 = { fg = c.nord8, bold = true },
    htmlH2 = { fg = c.nord8 },
    markdownHeadingDelimiter = { fg = c.nord7 },
    markdownCode = { fg = c.nord7 },
    markdownCodeBlock = { fg = c.nord4 },
    markdownH1 = { fg = c.nord8, bold = true },
    markdownH2 = { fg = c.nord8 },
    markdownLinkText = { fg = c.nord8, underline = true },
    markdownBlockquote = { fg = c.nord7 },
    markdownFootnote = { fg = c.nord7 },
    markdownId = { fg = c.nord7 },
    markdownIdDeclaration = { fg = c.nord7 },
    markdownUrl = { fg = c.nord4 },

    -- DEBUG
    debugPC = { bg = c.nord2 },
    debugBreakpoint = { bg = c.nord2, fg = c.nord9 },

    -- TREESITTER (treesitter-nvim highlighting)
    -- Misc
    ["@comment"] = { fg = c.nord3_bright, italic = false },
    ["@error"] = { fg = c.nord11, bold = true },
    ["@keyword.directive"] = { fg = c.nord9 },
    ["@preproc"] = { link = "@keyword.directive" },
    ["@keyword.directive.define"] = { fg = c.nord9 },
    ["@define"] = { link = "@keyword.directive.define" },
    ["@operator"] = { fg = c.nord9 },

    -- Punctuation
    ["@punctuation.delimiter"] = { fg = c.nord6 },
    ["@punctuation.bracket"] = { fg = c.nord8 },
    ["@markup.list"] = { fg = c.nord9 },
    ["@markup.list.unchecked"] = { fg = c.nord8 },
    ["@markup.list.checked"] = { fg = c.nord7 },
    ["@punctuation.special"] = { link = "@markup.list" },

    -- Literals
    ["@string"] = { fg = c.nord14 },
    ["@string.regexp"] = { fg = c.nord13 },
    ["@string.regex"] = { link = "@string.regexp" },
    ["@string.escape"] = { fg = c.nord13 },
    ["@markup.link.label"] = { fg = c.nord13 },
    ["@string.special"] = { link = "@markup.link.label" },
    ["@character"] = { fg = c.nord14 },
    ["@character.special"] = { fg = c.nord13 },
    ["@boolean"] = { fg = c.nord9 },
    ["@number"] = { fg = c.nord15 },
    ["@number.float"] = { fg = c.nord15 },
    ["@float"] = { link = "@number.float" },

    -- Functions
    ["@function"] = { fg = c.nord8 },
    ["@function.builtin"] = { fg = c.nord8 },
    ["@function.call"] = { fg = c.nord8 },
    ["@function.macro"] = { fg = c.nord9 },
    ["@function.method"] = { fg = c.nord8 },
    ["@method"] = { link = "@function.method" },
    ["@function.method.call"] = { fg = c.nord8 },
    ["@method.call"] = { link = "@function.method.call" },
    ["@constructor"] = { fg = c.nord8 },
    ["@variable.parameter"] = { fg = c.nord8 },
    ["@parameter"] = { link = "@variable.parameter" },

    -- Keywords
    ["@keyword"] = { fg = c.nord9 },
    ["@keyword.function"] = { fg = c.nord9 },
    ["@keyword.operator"] = { fg = c.nord9 },
    ["@keyword.return"] = { fg = c.nord9 },
    ["@keyword.conditional"] = { fg = c.nord9 },
    ["@conditional"] = { link = "@keyword.conditional" },
    ["@keyword.repeat"] = { fg = c.nord9 },
    ["@repeat"] = { link = "@keyword.repeat" },
    ["@keyword.debug"] = { fg = c.nord4 },
    ["@debug"] = { link = "@keyword.debug" },
    ["@label"] = { fg = c.nord7 },
    ["@keyword.import"] = { fg = c.nord9 },
    ["@include"] = { link = "@keyword.import" },
    ["@keyword.exception"] = { fg = c.nord9 },
    ["@exception"] = { link = "@keyword.exception" },

    -- Types
    ["@type"] = { fg = c.nord7 },
    ["@type.builtin"] = { fg = c.nord9 },
    ["@type.definition"] = { fg = c.nord7 },
    ["@type.qualifier"] = { fg = c.nord9 },
    ["@keyword.storage"] = { fg = c.nord9 },
    ["@storageclass"] = { link = "@keyword.storage" },
    ["@attribute"] = { fg = c.nord4 },
    ["@variable.member"] = { fg = c.nord4 },
    ["@field"] = { link = "@variable.member" },
    ["@property"] = { fg = c.nord4 },

    -- Identifiers
    ["@variable"] = { fg = c.nord4 },
    ["@variable.builtin"] = { fg = c.nord9 },
    ["@constant"] = { fg = c.nord4 },
    ["@constant.builtin"] = { fg = c.nord9 },
    ["@constant.macro"] = { fg = c.nord9 },
    ["@module"] = { fg = c.nord4 },
    ["@namespace"] = { link = "@module" },
    ["@string.special.symbol"] = { fg = c.nord4 },
    ["@symbol"] = { link = "@string.special.symbol" },

    -- Text
    ["@text"] = { fg = c.nord4 },
    ["@markup.strong"] = { bold = true },
    ["@text.strong"] = { link = "@markup.strong" },
    ["@markup.italic"] = { italic = true },
    ["@text.emphasis"] = { link = "@markup.italic" },
    ["@markup.underline"] = { underline = true },
    ["@text.underline"] = { link = "@markup.underline" },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@text.strike"] = { link = "@markup.strikethrough" },
    ["@markup.heading"] = { fg = c.nord8, bold = true },
    ["@markup.heading.1.markdown"] = { fg = c.nord9, bold = true },
    ["@markup.heading.2.markdown"] = { fg = c.nord15, bold = true },
    ["@markup.heading.3.markdown"] = { fg = c.nord14, bold = true },
    ["@markup.heading.4.markdown"] = { fg = c.nord13, bold = true },
    ["@markup.heading.5.markdown"] = { fg = c.nord12, bold = true },
    ["@markup.heading.6.markdown"] = { fg = c.nord11, bold = true },
    ["@text.title"] = { link = "@markup.heading" },
    ["@markup.raw"] = { fg = c.nord7 },
    ["@text.literal"] = { link = "@markup.raw" },
    ["@markup.link.url"] = { fg = c.nord14, underline = true, sp = c.nord14 },
    ["@text.uri"] = { link = "@markup.link.url" },
    ["@markup.link.label.markdown_inline"] = { fg = c.nord14 },
    ["@markup.math"] = { fg = c.nord7 },
    ["@text.math"] = { link = "@markup.math" },
    ["@markup.environment"] = { fg = c.nord7 },
    ["@text.environment"] = { link = "@markup.environment" },
    ["@markup.environment.name"] = { fg = c.nord9 },
    ["@text.environment.name"] = { link = "@markup.environment.name" },
    ["@markup.link"] = { fg = c.nord7 },
    ["@text.reference"] = { link = "@markup.link" },
    ["@comment.todo"] = { fg = c.nord9 },
    ["@text.todo"] = { link = "@comment.todo" },
    ["@comment.note"] = { fg = c.nord9 },
    ["@text.note"] = { link = "@comment.note" },
    ["@comment.warning"] = { fg = c.nord13 },
    ["@text.warning"] = { link = "@comment.warning" },
    ["@comment.error"] = { fg = c.nord11 },
    ["@text.danger"] = { link = "@comment.error" },
    ["@text.diff.add"] = { link = "DiffAdd" },
    ["@text.diff.delete"] = { link = "DiffDelete" },
    ["@diff.plus"] = { link = "DiffAdd" },
    ["@diff.minus"] = { link = "DiffDelete" },
    ["@diff.delta"] = { link = "DiffChange" },

    -- Tags
    ["@tag"] = { fg = c.nord9 },
    ["@tag.attribute"] = { fg = c.nord7 },
    ["@tag.delimiter"] = { fg = c.nord9 },

    -- Conceal
    ["@conceal"] = { fg = "NONE", bg = "NONE" },

    -- LSP Semantic Token Groups
    ["@lsp.type.class"] = { link = "@type" },
    ["@lsp.type.comment"] = { link = "@comment" },
    ["@lsp.type.enum"] = { link = "@type" },
    ["@lsp.type.enumMember"] = { link = "@constant" },
    ["@lsp.type.field"] = { link = "@field" },
    ["@lsp.type.function"] = { link = "@function" },
    ["@lsp.type.interface"] = { link = "@type" },
    ["@lsp.type.keyword"] = { link = "@keyword" },
    ["@lsp.type.method"] = { link = "@function.method" },
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.type.struct"] = { link = "@type" },
    ["@lsp.type.typeParameter"] = { link = "@variable.parameter" },
    ["@lsp.type.variable"] = {},
    ["@lsp.typemod.method.defaultLibrary"] = { link = "@function.builtin" },
    ["@lsp.typemod.function.defaultLibrary"] = { link = "@function.builtin" },
    ["@lsp.typemod.operator.injected"] = { link = "@operator" },
    ["@lsp.typemod.string.injected"] = { link = "@string" },
    ["@lsp.typemod.variable.defaultLibrary"] = { link = "@variable.builtin" },
    ["@lsp.typemod.variable.injected"] = { link = "@variable" },

    -- GIT SIGNS
    GitGutterAdd = { fg = c.nord14 },
    GitGutterChange = { fg = c.nord13 },
    GitGutterDelete = { fg = c.nord11 },
    GitGutterChangeDelete = { fg = c.nord11 },

    -- SIGNIFY
    SignifySignAdd = { fg = c.nord14 },
    SignifySignChange = { fg = c.nord13 },
    SignifySignDelete = { fg = c.nord11 },
    SignifySignChangeDelete = { fg = c.nord11 },

    -- FUGITIVE
    gitcommitSelectedFile = { fg = c.nord14 },
    gitcommitDiscardedFile = { fg = c.nord11 },
    gitcommitUntrackedFile = { fg = c.nord11 },

    -- TELESCOPE
    TelescopeBorder = { fg = c.nord3 },
    TelescopePromptBorder = { fg = c.nord8 },
    TelescopeResultsBorder = { fg = c.nord3 },
    TelescopePreviewBorder = { fg = c.nord3 },
    TelescopeMatching = { fg = c.nord13, bold = true },
    TelescopePromptPrefix = { fg = c.nord8 },
    TelescopeSelection = { fg = c.nord6, bg = c.nord3 },
    TelescopeSelectionCaret = { fg = c.nord13 },

    -- NEOGIT
    NeogitBranch = { fg = c.nord8, bold = true },
    NeogitRemote = { fg = c.nord9, bold = true },
    NeogitHunkHeader = { fg = c.nord4, bg = c.nord3 },
    NeogitHunkHeaderHighlight = { fg = c.nord13, bg = c.nord3, bold = true },
    NeogitDiffAddHighlight = { fg = c.nord14, bg = c.nord2 },
    NeogitDiffDeleteHighlight = { fg = c.nord11, bg = c.nord2 },
    NeogitDiffContextHighlight = { fg = c.nord4, bg = c.nord2 },

    -- MINI.NVIM
    MiniCompletionActiveParameter = { underline = true },
    MiniCursorword = { bg = c.nord3 },
    MiniCursorwordCurrent = { bg = "NONE" },
    MiniIndentscopeSymbol = { fg = c.nord3 },
    MiniIndentscopeSymbolOff = { fg = c.nord3 },
    MiniJump = { fg = c.nord0, bg = c.nord8 },
    MiniJump2dSpot = { fg = c.nord0, bg = c.nord8 },
    MiniJump2dSpotUnique = { fg = c.nord0, bg = c.nord8 },
    MiniJump2dSpotAhead = { fg = c.nord0, bg = c.nord8 },
    MiniJump2dSpotDim = { fg = c.nord3_bright },
    MiniTrailspace = { fg = c.nord11, bg = c.nord11 },
    MiniTablineCurrent = { fg = c.nord8, bg = c.nord3 },
    MiniTablineVisible = { fg = c.nord4, bg = c.nord2 },
    MiniTablineHidden = { fg = c.nord4, bg = c.nord1 },
    MiniTablineModifiedCurrent = { fg = c.nord13, bg = c.nord3 },
    MiniTablineModifiedVisible = { fg = c.nord13, bg = c.nord2 },
    MiniTablineModifiedHidden = { fg = c.nord13, bg = c.nord1 },
    MiniTablineFill = { fg = c.nord4, bg = c.nord1 },
    MiniTablineTabpagesection = { fg = c.nord4, bg = c.nord8 },
    MiniSurround = { bg = c.nord8 },
    MiniStatuslineModeNormal = { fg = c.nord0, bg = c.nord13 },
    MiniStatuslineModeInsert = { fg = c.nord0, bg = c.nord8 },
    MiniStatuslineModeVisual = { fg = c.nord0, bg = c.nord14 },
    MiniStatuslineModeReplace = { fg = c.nord0, bg = c.nord11 },
    MiniStatuslineModeCommand = { fg = c.nord0, bg = c.nord9 },
    MiniStatuslineModeOther = { fg = c.nord0, bg = c.nord12 },
    MiniStatuslineDevinfo = { fg = c.nord4, bg = c.nord2 },
    MiniStatuslineFilename = { fg = c.nord4, bg = c.nord1 },
    MiniStatuslineFileinfo = { fg = c.nord4, bg = c.nord2 },
    MiniStarterCurrent = { fg = "NONE", bg = c.nord1 },
    MiniStarterFooter = { fg = c.nord4 },
    MiniStarterHeader = { fg = c.nord8 },
    MiniStarterInactive = { fg = c.nord3 },
    MiniStarterItem = { fg = c.nord4 },
    MiniStarterItemBullet = { fg = c.nord8 },
    MiniStarterItemPrefix = { fg = c.nord8 },
    MiniStarterSection = { fg = c.nord3_bright },
    MiniStarterQuery = { fg = c.nord4 },
    MiniPickBorder = { fg = c.nord3, bg = c.nord0 },
    MiniPickBorderBusy = { fg = c.nord8, bg = c.nord0 },
    MiniPickBorderText = { fg = c.nord4, bg = c.nord0 },
    MiniPickIconDirectory = { fg = c.nord8, bg = c.nord0 },
    MiniPickIconFile = { fg = c.nord8, bg = c.nord0 },
    MiniPickHeader = { fg = c.nord4, bg = c.nord0 },
    MiniPickMatchCurrent = { fg = "NONE", bg = c.nord2 },
    MiniPickMatchMarked = { fg = c.nord8, bg = c.nord0 },
    MiniPickMatchRanges = { fg = c.nord13, bg = c.nord0 },
    MiniPickNormal = { fg = c.nord4 },
    MiniPickPreviewLine = { bg = c.nord2 },
    MiniPickPreviewRegion = { bg = c.nord2 },
    MiniPickPrompt = { fg = c.nord4, bg = c.nord0 },
    MiniOperatorsExchangeFrom = { fg = c.nord4, bg = c.nord11 },
    MiniMapNormal = { fg = c.nord2, bg = c.nord1 },
    MiniMapSymbolCount = { fg = c.nord4, bg = c.nord0 },
    MiniMapSymbolLine = { fg = c.nord4, bg = c.nord1 },
    MiniMapSymbolView = { fg = c.nord4, bg = c.nord1 },

    -- TERMINAL COLORS
    terminal_color_0 = c.nord1,
    terminal_color_1 = c.nord11,
    terminal_color_2 = c.nord14,
    terminal_color_3 = c.nord13,
    terminal_color_4 = c.nord9,
    terminal_color_5 = c.nord15,
    terminal_color_6 = c.nord8,
    terminal_color_7 = c.nord5,
    terminal_color_8 = c.nord3,
    terminal_color_9 = c.nord11,
    terminal_color_10 = c.nord14,
    terminal_color_11 = c.nord13,
    terminal_color_12 = c.nord9,
    terminal_color_13 = c.nord15,
    terminal_color_14 = c.nord7,
    terminal_color_15 = c.nord6,

    -- HEALTH
    healthError = { fg = c.nord11 },
    healthSuccess = { fg = c.nord14 },
    healthWarning = { fg = c.nord13 },

    -- DEPRECATED (links to new groups)
    TSAnnotation = { link = "@attribute" },
    TSAttribute = { link = "@attribute" },
    TSBoolean = { link = "@boolean" },
    TSCharacter = { link = "@character" },
    TSComment = { link = "@comment" },
    TSConditional = { link = "@keyword.conditional" },
    TSConstant = { link = "@constant" },
    TSConstBuiltin = { link = "@constant.builtin" },
    TSConstMacro = { link = "@constant.macro" },
    TSConstructor = { link = "@constructor" },
    TSDebug = { link = "@keyword.debug" },
    TSDefine = { link = "@keyword.directive.define" },
    TSDelimiter = { link = "@punctuation.delimiter" },
    TSEmphasis = { link = "@markup.italic" },
    TSError = { link = "@error" },
    TSException = { link = "@keyword.exception" },
    TSField = { link = "@variable.member" },
    TSFloat = { link = "@number.float" },
    TSFuncBuiltin = { link = "@function.builtin" },
    TSFuncMacro = { link = "@function.macro" },
    TSFunction = { link = "@function" },
    TSFunctionCall = { link = "@function.call" },
    TSInclude = { link = "@keyword.import" },
    TSKeyword = { link = "@keyword" },
    TSKeywordFunction = { link = "@keyword.function" },
    TSKeywordOperator = { link = "@keyword.operator" },
    TSKeywordReturn = { link = "@keyword.return" },
    TSLabel = { link = "@label" },
    TSLiteral = { link = "@string" },
    TSMath = { link = "@markup.math" },
    TSMethod = { link = "@function.method" },
    TSMethodCall = { link = "@function.method.call" },
    TSNamespace = { link = "@module" },
    TSNone = { link = "@variable" },
    TSNumber = { link = "@number" },
    TSOperator = { link = "@operator" },
    TSParameter = { link = "@variable.parameter" },
    TSParameterReference = { link = "@variable.parameter" },
    TSPreProc = { link = "@keyword.directive" },
    TSProperty = { link = "@variable.member" },
    TSPunctBracket = { link = "@punctuation.bracket" },
    TSPunctDelimiter = { link = "@punctuation.delimiter" },
    TSPunctSpecial = { link = "@punctuation.special" },
    TSRepeat = { link = "@keyword.repeat" },
    TSStorageClass = { link = "@keyword.storage" },
    TSStorageClassLifetime = { link = "@keyword.storage" },
    TSString = { link = "@string" },
    TSStringEscape = { link = "@string.escape" },
    TSStringRegex = { link = "@string.regexp" },
    TSStrong = { link = "@markup.strong" },
    TSStructure = { link = "@type" },
    TSSymbol = { link = "@string.special.symbol" },
    TSTag = { link = "@tag" },
    TSTagAttribute = { link = "@tag.attribute" },
    TSTagDelimiter = { link = "@tag.delimiter" },
    TSText = { link = "@text" },
    TSTextReference = { link = "@text.reference" },
    TSTitle = { link = "@markup.heading" },
    TSType = { link = "@type" },
    TSTypeBuiltin = { link = "@type.builtin" },
    TSTypeDefinition = { link = "@type.definition" },
    TSUnderline = { link = "@markup.underline" },
    TSVariable = { link = "@variable" },
    TSVariableBuiltin = { link = "@variable.builtin" },
    TSWarning = { link = "@comment.warning" },
  }
end

local function setup()
  vim.cmd "highlight clear"
  if vim.fn.exists "syntax_on" then
    vim.cmd "syntax reset"
  end
  vim.cmd "set t_Co=256"
  vim.o.background = "dark"
  vim.o.termguicolors = true
  vim.g.colors_name = "nord"

  local highlight_groups = get_highlight_groups()

  for group, attrs in pairs(highlight_groups) do
    if group:match "terminal_color_" then
      vim.g[group] = attrs
    else
      vim.api.nvim_set_hl(0, group, attrs)
    end
  end
end

setup()
