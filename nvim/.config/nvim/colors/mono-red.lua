-- Calm ink on the desktop's black: soft distinct code colors, red only for the cursor and errors.
vim.cmd "highlight clear"
vim.g.colors_name = "mono-red"
vim.o.background = "dark"

local c = {
  bg = "#0a0a0a", surface = "#151515", hover = "#232323", border = "#262626", line = "#454545",
  comment = "#7a7a7a", muted = "#8c8c8c", subtle = "#bdbdbd", text = "#ececec",
  red = "#ef2b33", bright = "#ff5a60", dark = "#8a151a", rose = "#d98a8d",
  violet = "#b294c7", sage = "#a3be8c", blue = "#8fb3d9", sand = "#d9c28f", peach = "#e09a76",
}

local function hi(groups, spec)
  for group in groups:gmatch "%S+" do
    vim.api.nvim_set_hl(0, group, spec)
  end
end

-- editor (Normal has no background, so kitty's translucency shows through)
hi("Normal NormalNC SignColumn FoldColumn EndOfBuffer NeoTreeNormal NeoTreeNormalNC", { fg = c.text })
hi("EndOfBuffer", { fg = c.border })
hi("NormalFloat Pmenu", { fg = c.text, bg = c.surface })
hi("FloatBorder WinSeparator NeoTreeWinSeparator", { fg = c.line })
hi("FloatTitle Title Directory NeoTreeDirectoryIcon NeoTreeRootName", { fg = c.blue, bold = true })
hi("NeoTreeDirectoryName", { fg = c.text })
hi("CursorLine CursorColumn ColorColumn", { bg = c.surface })
hi("PmenuSel", { fg = c.text, bg = "#2a3441", bold = true })
hi("PmenuSbar", { bg = c.surface })
hi("PmenuThumb", { bg = c.line })
hi("LineNr NonText Whitespace", { fg = c.line })
hi("CursorLineNr", { fg = c.red, bold = true })
hi("Cursor TermCursor", { fg = c.bg, bg = c.red })
hi("Visual", { bg = "#2e2a3d" })
hi("Search", { fg = c.text, bg = "#4a4128" })
hi("IncSearch CurSearch Substitute", { fg = c.bg, bg = c.sand, bold = true })
hi("MatchParen", { fg = c.sand, bg = c.hover, bold = true })
hi("Folded", { fg = c.muted, bg = c.surface })
hi("StatusLine", { fg = c.text, bg = c.surface })
hi("StatusLineNC TabLine", { fg = c.muted, bg = c.surface })
hi("TabLineFill", { bg = c.bg })
hi("TabLineSel", { fg = c.text, bg = c.hover, bold = true })
hi("WinBar", { fg = c.subtle })
hi("WinBarNC", { fg = c.muted })
hi("ModeMsg MoreMsg Question", { fg = c.text, bold = true })
hi("ErrorMsg", { fg = c.bright, bold = true })
hi("WarningMsg", { fg = c.sand })

-- syntax (Tree-sitter groups link to these)
hi("Comment", { fg = c.comment, italic = true })
hi("Statement Keyword Conditional Repeat Exception PreProc Include Define Macro", { fg = c.violet })
hi("String Character", { fg = c.sage })
hi("Number Float Boolean Constant", { fg = c.peach })
hi("Function", { fg = c.blue })
hi("Identifier @variable", { fg = c.text })
hi("Type StorageClass Structure Typedef", { fg = c.sand })
hi("Operator Delimiter @punctuation", { fg = c.muted })
hi("Special SpecialChar Tag @variable.builtin", { fg = c.peach })
hi("@property @variable.member", { fg = c.subtle })
hi("Todo", { fg = c.bg, bg = c.sand, bold = true })
hi("Underlined", { underline = true })
hi("Error", { fg = c.bright })

-- diagnostics and changes (red means a problem or a removal)
hi("DiagnosticError", { fg = c.bright })
hi("DiagnosticWarn", { fg = c.sand })
hi("DiagnosticInfo", { fg = c.blue })
hi("DiagnosticHint", { fg = c.muted })
hi("DiagnosticOk", { fg = c.sage })
for name, color in pairs { Error = c.bright, Warn = c.sand, Info = c.blue, Hint = c.muted } do
  hi("DiagnosticUnderline" .. name, { undercurl = true, sp = color })
end
hi("Added GitSignsAdd NeoTreeGitAdded NeoTreeGitUntracked", { fg = c.sage })
hi("Changed GitSignsChange NeoTreeGitModified", { fg = c.sand })
hi("Removed GitSignsDelete NeoTreeGitDeleted", { fg = c.red })
hi("DiffAdd", { bg = "#142414" })
hi("DiffChange", { bg = "#262012" })
hi("DiffDelete", { fg = c.dark, bg = "#2a0f11" })
hi("DiffText", { bg = "#443818" })

-- built-in terminal, same as kitty
local term = {
  c.surface, c.red, "#cfcfcf", c.subtle, "#9a9a9a", c.rose, "#b4b4b4", c.subtle,
  "#666666", c.bright, "#e8e8e8", "#e6e6e6", "#b8b8b8", "#eab0b2", "#d4d4d4", c.text,
}
for i, color in ipairs(term) do
  vim.g["terminal_color_" .. (i - 1)] = color
end

-- mode blocks at both ends of the AstroNvim status line
for mode, color in pairs {
  Normal = c.blue, Insert = c.sage, Visual = c.violet, Replace = c.red, Command = c.peach, Terminal = c.sand,
} do
  hi("Heirline" .. mode, { fg = color, bg = c.surface })
end
