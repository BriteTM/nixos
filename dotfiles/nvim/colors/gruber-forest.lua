vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end

vim.o.termguicolors = true
vim.g.colors_name = "gruber-forest"

local p = {
  bg        = "#091d13",
  bg_alt    = "#06140d",
  base0     = "#05100a",
  base1     = "#0c2418",
  base2     = "#112e20",
  base3     = "#183b2a",
  base4     = "#224d38",
  base5     = "#32664d",
  base6     = "#4d7361",
  base7     = "#7ea893",
  base8     = "#baebd2",
  fg        = "#baebd2",
  fg_alt    = "#7ea893",

  red       = "#e06c65",
  orange    = "#d96b52",
  green     = "#27f58c",
  emerald   = "#45ae79",
  moss      = "#8fd460",
  teal      = "#5cd6c8",
  yellow    = "#d9cdb8",
  blue      = "#68b5c9",
  dark_blue = "#1b4332",
  magenta   = "#c98a7c",
  violet    = "#8ab8a8",
  cyan      = "#5cd6c8",
  dark_cyan = "#1c4a3e",
}

local hi = function(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- Core Editor UI
hi("Normal",       { fg = p.fg, bg = p.bg })
hi("NormalNC",     { fg = p.fg, bg = p.bg })
hi("NormalFloat",  { fg = p.fg, bg = p.base2 })
hi("FloatBorder",  { fg = p.emerald, bg = p.base2 })
hi("FloatTitle",   { fg = p.green, bg = p.base2, bold = true })
hi("Cursor",       { fg = p.bg, bg = p.red })
hi("TermCursor",   { fg = p.bg, bg = p.red })
hi("CursorLine",   { bg = p.base1 })
hi("CursorColumn", { bg = p.base1 })
hi("ColorColumn",  { bg = p.base1 })
hi("LineNr",       { fg = p.base6 })
hi("CursorLineNr", { fg = p.green, bold = true })
hi("SignColumn",   { fg = p.base6, bg = p.bg })
hi("FoldColumn",   { fg = p.base6, bg = p.bg })
hi("Folded",       { fg = p.fg_alt, bg = p.base2 })
hi("VertSplit",    { fg = p.base4, bg = p.bg })
hi("WinSeparator", { fg = p.base4, bg = p.bg })
hi("Visual",       { bg = p.base4 })
hi("VisualNOS",    { bg = p.base4 })
hi("Search",       { fg = p.bg, bg = p.green, bold = true })
hi("IncSearch",    { fg = p.bg, bg = p.orange, bold = true })
hi("CurSearch",    { fg = p.bg, bg = p.orange, bold = true })
hi("MatchParen",   { fg = p.green, bg = p.base4, bold = true })
hi("NonText",      { fg = p.base5 })
hi("Whitespace",   { fg = p.base4 })
hi("SpecialKey",   { fg = p.base6 })
hi("Directory",    { fg = p.teal, bold = true })
hi("Title",        { fg = p.green, bold = true })
hi("ErrorMsg",     { fg = p.red, bold = true })
hi("WarningMsg",   { fg = p.yellow, bold = true })
hi("MoreMsg",      { fg = p.emerald })
hi("Question",     { fg = p.teal })

-- Statusline & Tabline
hi("StatusLine",   { fg = p.fg, bg = p.base2 })
hi("StatusLineNC", { fg = p.base6, bg = p.base1 })
hi("TabLine",      { fg = p.base6, bg = p.base1 })
hi("TabLineFill",  { bg = p.bg_alt })
hi("TabLineSel",   { fg = p.fg, bg = p.base3, bold = true })

-- Popup Menu & Completion (corfu -> Pmenu / blink.cmp)
hi("Pmenu",         { fg = p.fg, bg = p.base2 })
hi("PmenuSel",      { fg = p.base8, bg = p.base4, bold = true })
hi("PmenuSbar",     { bg = p.base1 })
hi("PmenuThumb",    { bg = p.emerald })
hi("PmenuExtra",    { fg = p.fg_alt, bg = p.base2 })
hi("PmenuExtraSel", { fg = p.fg_alt, bg = p.base4 })
hi("BlinkCmpMenu",          { fg = p.fg, bg = p.base2 })
hi("BlinkCmpMenuBorder",    { fg = p.emerald, bg = p.base2 })
hi("BlinkCmpMenuSelection", { fg = p.base8, bg = p.base4, bold = true })
hi("BlinkCmpDoc",           { fg = p.fg, bg = p.base2 })
hi("BlinkCmpDocBorder",     { fg = p.emerald, bg = p.base2 })

-- Standard Syntax (matched to Doom semantic mappings)
hi("Comment",      { fg = p.base6, italic = true })
hi("SpecialComment", { fg = p.emerald, italic = true })
hi("Constant",     { fg = p.orange })
hi("String",       { fg = p.moss })
hi("Character",    { fg = p.moss })
hi("Number",       { fg = p.orange })
hi("Boolean",      { fg = p.orange })
hi("Float",        { fg = p.orange })
hi("Identifier",   { fg = p.fg })
hi("Function",     { fg = p.teal })
hi("Statement",    { fg = p.emerald })
hi("Conditional",  { fg = p.emerald })
hi("Repeat",       { fg = p.emerald })
hi("Label",        { fg = p.emerald })
hi("Operator",     { fg = p.base7 })
hi("Keyword",      { fg = p.emerald })
hi("Exception",    { fg = p.emerald })
hi("PreProc",      { fg = p.emerald })
hi("Include",      { fg = p.emerald })
hi("Define",       { fg = p.emerald })
hi("Macro",        { fg = p.teal })
hi("PreCondit",    { fg = p.emerald })
hi("Type",         { fg = p.yellow })
hi("StorageClass", { fg = p.emerald })
hi("Structure",    { fg = p.yellow })
hi("Typedef",      { fg = p.yellow })
hi("Special",      { fg = p.teal })
hi("SpecialChar",  { fg = p.orange })
hi("Tag",          { fg = p.teal })
hi("Delimiter",    { fg = p.base7 })
hi("Debug",        { fg = p.red })
hi("Underlined",   { underline = true })
hi("Error",        { fg = p.red, bold = true })
hi("Todo",         { fg = p.bg, bg = p.green, bold = true })

-- Treesitter
hi("@variable",                   { fg = p.fg })
hi("@variable.builtin",           { fg = p.teal })
hi("@variable.parameter",         { fg = p.fg })
hi("@variable.member",            { fg = p.fg })
hi("@constant",                   { fg = p.orange })
hi("@constant.builtin",           { fg = p.orange })
hi("@constant.macro",             { fg = p.orange })
hi("@module",                     { fg = p.yellow })
hi("@string",                     { fg = p.moss })
hi("@string.documentation",       { fg = p.emerald })
hi("@string.escape",              { fg = p.orange })
hi("@character",                  { fg = p.moss })
hi("@number",                     { fg = p.orange })
hi("@boolean",                    { fg = p.orange })
hi("@float",                      { fg = p.orange })
hi("@function",                   { fg = p.teal })
hi("@function.builtin",           { fg = p.teal })
hi("@function.call",              { fg = p.teal })
hi("@function.macro",             { fg = p.teal })
hi("@function.method",            { fg = p.teal })
hi("@function.method.call",       { fg = p.teal })
hi("@constructor",                { fg = p.yellow })
hi("@operator",                   { fg = p.base7 })
hi("@keyword",                    { fg = p.emerald })
hi("@keyword.function",           { fg = p.emerald })
hi("@keyword.operator",           { fg = p.emerald })
hi("@keyword.return",             { fg = p.emerald })
hi("@keyword.import",             { fg = p.emerald })
hi("@keyword.conditional",        { fg = p.emerald })
hi("@keyword.repeat",             { fg = p.emerald })
hi("@type",                       { fg = p.yellow })
hi("@type.builtin",               { fg = p.yellow })
hi("@type.definition",            { fg = p.yellow })
hi("@attribute",                  { fg = p.magenta })
hi("@property",                   { fg = p.fg })
hi("@comment",                    { fg = p.base6, italic = true })
hi("@comment.documentation",      { fg = p.emerald, italic = true })
hi("@punctuation.delimiter",      { fg = p.base7 })
hi("@punctuation.bracket",        { fg = p.base7 })
hi("@punctuation.special",        { fg = p.teal })

-- Diagnostics (flymake -> vim.diagnostic)
hi("DiagnosticError",            { fg = p.red })
hi("DiagnosticWarn",             { fg = p.yellow })
hi("DiagnosticInfo",             { fg = p.teal })
hi("DiagnosticHint",             { fg = p.emerald })
hi("DiagnosticUnderlineError",   { undercurl = true, sp = p.red })
hi("DiagnosticUnderlineWarn",    { undercurl = true, sp = p.yellow })
hi("DiagnosticUnderlineInfo",    { undercurl = true, sp = p.teal })
hi("DiagnosticUnderlineHint",    { undercurl = true, sp = p.emerald })
hi("DiagnosticFloatingError",    { fg = p.red, bg = p.base2 })
hi("DiagnosticFloatingWarn",     { fg = p.yellow, bg = p.base2 })
hi("DiagnosticFloatingInfo",     { fg = p.teal, bg = p.base2 })
hi("DiagnosticFloatingHint",     { fg = p.emerald, bg = p.base2 })

-- Git Signs & Diffs
hi("DiffAdd",      { bg = p.dark_blue })
hi("DiffChange",   { bg = p.dark_cyan })
hi("DiffDelete",   { fg = p.red, bg = p.base1 })
hi("DiffText",     { bg = p.base4, bold = true })
hi("GitSignsAdd",    { fg = p.emerald })
hi("GitSignsChange", { fg = p.yellow })
hi("GitSignsDelete", { fg = p.red })

-- Telescope & Oil
hi("TelescopeNormal",         { fg = p.fg, bg = p.bg_alt })
hi("TelescopeBorder",         { fg = p.emerald, bg = p.bg_alt })
hi("TelescopePromptNormal",   { fg = p.fg, bg = p.base1 })
hi("TelescopePromptBorder",   { fg = p.emerald, bg = p.base1 })
hi("TelescopePromptTitle",    { fg = p.bg, bg = p.green, bold = true })
hi("TelescopePreviewTitle",   { fg = p.bg, bg = p.teal, bold = true })
hi("TelescopeResultsTitle",   { fg = p.bg, bg = p.emerald, bold = true })
hi("TelescopeSelection",      { fg = p.base8, bg = p.base4, bold = true })
hi("TelescopeSelectionCaret", { fg = p.green, bg = p.base4 })
hi("TelescopeMatching",       { fg = p.green, bold = true })
hi("OilDir",                  { fg = p.teal, bold = true })
hi("OilFile",                 { fg = p.fg })
