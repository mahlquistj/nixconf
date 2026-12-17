-- Matugen template: modules/templates/neovim.lua
--
-- Rendered on every wallpaper change to ~/.cache/nvim/matugen.lua, which the
-- luaConfigRC.matugen entry in modules/programs/neovim.nix dofiles at startup and
-- on SIGUSR1 (so editing here needs a rebuild, but not a neovim restart).
--
-- Colour strategy, measured across the wallpapers in Pictures/Wallpapers:
--
--   * The eight accent hues are ONE role (`tertiary`) rotated with set_hue. The
--     role supplies lightness and chroma, so the hues follow the wallpaper and stay
--     readable in BOTH palettes: worst case 6.6:1 (dark) and 4.1:1 (light).
--   * The angles are 5/36/78/147/186/216/258/324 rather than an even 45 degrees.
--     Perceptual spacing is uneven — 45 degrees apart can still be deltaE 10 — and
--     these angles maximise the *closest* pair (15.3 vs 10.2 for even spacing).
--     The weakest neighbours are 78 (khaki) and 147 (mint): nothing that is
--     compared side by side sits on both.
--   * Do NOT chain `lighten:` or `set_lightness:` after `set_hue:`. matugen
--     desaturates that combination to grey, and a pinned lightness is wrong in one
--     of the two palettes. `set_saturation` is likewise avoided: it pushed two
--     hues under 3.5:1 in light mode.
--   * Material *container* roles are background fills, never text colours. The
--     upstream template put them in base0C/0D/0E, which made ~90 highlight groups
--     near-invisible; here they are used only for Visual/diff/selection fills.

local ok_b16, b16 = pcall(require, "base16-colorscheme")

-- base16 scheme slots. The plugin links most treesitter captures onto these, so
-- fixing them is what restores the groups that were previously unreadable.
local base = {
  base00 = "{{ colors.background.default.hex }}",             -- background
  base01 = "{{ colors.surface_container_lowest.default.hex }}",
  base02 = "{{ colors.surface_container_low.default.hex }}",
  base03 = "{{ colors.outline.default.hex }}",                -- comments: readable
  base04 = "{{ colors.on_surface_variant.default.hex }}",     -- dimmed foreground
  base05 = "{{ colors.on_surface.default.hex }}",             -- default foreground
  base06 = "{{ colors.on_surface.default.hex }}",             -- bright foreground
  base07 = "{{ colors.on_surface.default.hex }}",             -- default foreground

  base08 = "{{ colors.tertiary.default.hex | set_hue: 5 }}",    -- red
  base09 = "{{ colors.tertiary.default.hex | set_hue: 36 }}",   -- orange
  base0A = "{{ colors.tertiary.default.hex | set_hue: 78 }}",   -- yellow
  base0B = "{{ colors.tertiary.default.hex | set_hue: 147 }}",  -- green
  base0C = "{{ colors.tertiary.default.hex | set_hue: 186 }}",  -- cyan
  base0D = "{{ colors.tertiary.default.hex | set_hue: 216 }}",  -- blue
  base0E = "{{ colors.tertiary.default.hex | set_hue: 258 }}",  -- purple
  base0F = "{{ colors.tertiary.default.hex | set_hue: 324 }}",  -- pink
}

if ok_b16 then
  b16.setup(base)
end

-- Accent colours for the captures base16 does not distinguish.
local c = {
  red    = "{{ colors.tertiary.default.hex | set_hue: 5 }}",
  sand   = "{{ colors.tertiary.default.hex | set_hue: 36 }}",
  khaki  = "{{ colors.tertiary.default.hex | set_hue: 78 }}",
  mint   = "{{ colors.tertiary.default.hex | set_hue: 147 }}",
  sky    = "{{ colors.tertiary.default.hex | set_hue: 186 }}",
  peri   = "{{ colors.tertiary.default.hex | set_hue: 216 }}",
  orchid = "{{ colors.tertiary.default.hex | set_hue: 258 }}",
  rose   = "{{ colors.tertiary.default.hex | set_hue: 324 }}",
}

local dim     = "{{ colors.on_surface_variant.default.hex }}"
local comment = "{{ colors.outline.default.hex }}"

local fill_visual  = "{{ colors.primary_container.default.hex }}"
local fg_visual    = "{{ colors.on_primary_container.default.hex }}"
local fill_add     = "{{ colors.tertiary_container.default.hex }}"
local fill_change  = "{{ colors.secondary_container.default.hex }}"
local fill_delete  = "{{ colors.error_container.default.hex }}"
local fg_container = "{{ colors.on_secondary_container.default.hex }}"

-- Set one highlight group, tolerating names this neovim build may not know.
local function hl(name, spec)
  pcall(vim.api.nvim_set_hl, 0, name, spec)
end

local function many(names, spec)
  for _, n in ipairs(names) do
    hl(n, spec)
  end
end

-- ---------------------------------------------------------------------------
-- Structure: keywords and control flow
-- ---------------------------------------------------------------------------
many({ "Keyword", "TSKeyword", "@keyword", "@keyword.function", "@keyword.return",
       "@keyword.modifier", "@keyword.type", "@keyword.coroutine", "@keyword.storage" },
     { fg = c.orchid })
many({ "@conditional", "@keyword.conditional", "@keyword.conditional.ternary",
       "@repeat", "@keyword.repeat", "@exception", "@keyword.exception",
       "Conditional", "TSConditional", "Repeat", "TSRepeat", "Exception", "TSException" },
     { fg = c.red })
many({ "@import", "@keyword.import", "@keyword.directive", "Include", "TSInclude",
       "PreProc", "PreCondit" },
     { fg = c.rose })
many({ "@operator", "Operator", "TSOperator" }, { fg = c.sky })
many({ "@label", "Label", "TSLabel" }, { fg = c.rose })

-- ---------------------------------------------------------------------------
-- Definitions and calls
-- ---------------------------------------------------------------------------
many({ "Function", "TSFunction", "@function", "@function.call", "@function.macro" },
     { fg = c.peri })
many({ "@function.builtin", "FunctionBuiltin", "TSFunctionBuiltin" }, { fg = c.sky })
many({ "Method", "TSMethod", "@function.method", "@function.method.call" },
     { fg = c.sky, italic = true })
many({ "@constructor", "Constructor", "TSConstructor" }, { fg = c.rose })

-- ---------------------------------------------------------------------------
-- Variables
--
-- Plain variables and text stay on_surface on purpose: they are the most common
-- tokens in any file, and colouring them is what makes everything look uniform.
-- ---------------------------------------------------------------------------
many({ "Identifier", "TSIdentifier", "@variable" }, { fg = base.base05 })
many({ "@variable.builtin", "TSVariableBuiltin", "@variable.member", "@field",
       "Field", "TSField" }, { fg = c.rose, italic = true })
many({ "@property", "Property", "TSProperty" }, { fg = c.peri })
many({ "@parameter", "@variable.parameter", "TSParameter", "TSParameterReference" },
     { fg = c.sand })
many({ "@constant", "@constant.builtin", "Constant", "TSConstant", "TSConstBuiltin" },
     { fg = c.sand, bold = true })
many({ "@module", "@module.builtin", "Directory", "TSModule" }, { fg = c.khaki })

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
many({ "Type", "TSType", "@type", "@type.definition" }, { fg = c.khaki })
many({ "TSTypeBuiltin", "@type.builtin", "@type.qualifier" }, { fg = c.khaki, italic = true })
many({ "Structure", "StorageClass", "TSStorageClass" }, { fg = c.khaki })
many({ "@attribute", "Tag", "TSTag", "TSTagAttribute" }, { fg = c.khaki })
many({ "TSTagDelimiter", "@tag.delimiter" }, { fg = dim })

-- ---------------------------------------------------------------------------
-- Values and text
-- ---------------------------------------------------------------------------
many({ "String", "TSString", "@string" }, { fg = c.mint })
many({ "@string.special", "@string.escape", "@string.regexp", "@string.documentation",
       "SpecialChar", "TSSpecialChar", "SpecialString", "TSSpecialString" },
     { fg = c.sky })
many({ "Number", "TSNumber", "@number", "@number.float", "Float", "TSFloat" },
     { fg = c.sand })
many({ "Boolean", "TSBoolean", "@boolean" }, { fg = c.khaki })
many({ "Character", "TSCharacter", "@character" }, { fg = c.mint })
many({ "Comment", "TSComment", "@comment", "@comment.todo", "@comment.note" },
     { fg = comment, italic = true })
many({ "@comment.error", "Error", "TSError" }, { fg = c.red, italic = true })
many({ "@comment.warning" }, { fg = c.khaki, italic = true })
many({ "Todo", "TSTodo" }, { fg = c.khaki, bold = true, italic = true })

-- ---------------------------------------------------------------------------
-- Punctuation stays quiet
-- ---------------------------------------------------------------------------
many({ "@punctuation", "@punctuation.bracket", "@punctuation.delimiter",
       "Delimiter", "TSDelimiter", "TSPunctDelimiter", "TSPunctBracket" },
     { fg = dim })
many({ "@punctuation.special", "TSPunctSpecial", "TSPunctModifier" }, { fg = c.rose })

-- ---------------------------------------------------------------------------
-- Markup (markdown, help, comments in prose)
-- ---------------------------------------------------------------------------
many({ "@text.title", "@text.title.1", "@text.title.2", "@text.title.3", "TSTitle",
       "Title" }, { fg = c.peri, bold = true })
many({ "@text.strong", "TSStrong" }, { fg = c.sand, bold = true })
many({ "@text.emphasis", "TSEmphasis" }, { fg = c.orchid, italic = true })
many({ "@text.uri", "@string.special.link", "HyperLink", "Underlined" },
     { fg = c.sky, underline = true })
many({ "@text.literal", "@markup.raw", "@markup.raw.block", "CodeBlock" },
     { fg = c.mint })
many({ "@markup.list", "@text.list", "BSTL" }, { fg = c.rose })
many({ "@markup.quote", "@text.quote" }, { fg = dim, italic = true })
many({ "@diff.plus", "diffAdded" }, { fg = c.mint })
many({ "@diff.minus", "diffRemoved" }, { fg = c.red })
many({ "@diff.delta", "diffChanged" }, { fg = c.khaki })

-- ---------------------------------------------------------------------------
-- Diagnostics: colour plus underline, so severity reads without interpretation
-- ---------------------------------------------------------------------------
hl("DiagnosticError", { fg = c.red, sp = c.red })
hl("DiagnosticWarn", { fg = c.khaki, sp = c.khaki })
hl("DiagnosticInfo", { fg = c.peri, sp = c.peri })
hl("DiagnosticHint", { fg = c.mint, sp = c.mint })
many({ "DiagnosticOk", "DiagnosticSignError", "LSPLightbulb" }, { fg = c.mint })
hl("DiagnosticSignWarn", { fg = c.khaki })
hl("DiagnosticSignInfo", { fg = c.peri })
hl("DiagnosticSignHint", { fg = c.mint })
hl("DiagnosticVirtualTextError", { link = "DiagnosticError" })
hl("DiagnosticVirtualTextWarn", { link = "DiagnosticWarn" })
hl("DiagnosticFloatingError", { link = "DiagnosticError" })
hl("DiagnosticFloatingWarn", { link = "DiagnosticWarn" })
hl("LspInlayHint", { fg = dim, italic = true, bg = base.base02 })

-- ---------------------------------------------------------------------------
-- LSP type modifiers: the difference between a constant and a mutable variable
-- ---------------------------------------------------------------------------
many({ "@lsp.typemod.variable.constant", "@lsp.typemod.variable.readonly",
       "@lsp.typemod.variable.defaultLibrary" }, { fg = c.sand })
hl("@lsp.typemod.variable.global", { fg = c.rose, italic = true })
hl("@lsp.typemod.function.async", { fg = c.peri, italic = true })
many({ "@lsp.typemod.function.builtin", "@lsp.typemod.function.defaultLibrary" },
     { fg = c.sky })
hl("@lsp.typemod.method.static", { fg = c.peri, bold = true })
hl("@lsp.typemod.operator.injected", { fg = c.rose })
hl("@lsp.typemod.string.injected", { fg = c.rose })

-- ---------------------------------------------------------------------------
-- Fills: container roles used as backgrounds, where they belong
-- ---------------------------------------------------------------------------
hl("Visual", { bg = fill_visual, fg = fg_visual })
hl("MatchParen", { fg = base.base00, bg = base.base0D, bold = true })
hl("Search", { fg = base.base00, bg = base.base0A })
hl("IncSearch", { fg = base.base00, bg = base.base0F })
hl("CurSearch", { fg = base.base00, bg = base.base0C })
hl("DiffAdd", { bg = fill_add, fg = c.mint })
hl("DiffDelete", { bg = fill_delete, fg = c.red })
hl("DiffChange", { bg = fill_change, fg = c.khaki })
hl("DiffText", { bg = fill_change, fg = c.peri, bold = true })
hl("IncMatch", { bg = fill_change, fg = base.base05 })
many({ "CmpItemAbbrMatch", "CmpItemAbbrMatchFuzzy", "BlinkCmpDocKeyword" },
     { fg = base.base0D, bold = true })
many({ "CmpItemKindFunction", "CmpItemKindMethod", "BlinkCmpKindFunction",
       "BlinkCmpKindMethod" }, { fg = c.peri })
many({ "CmpItemKindVariable", "BlinkCmpKindVariable" }, { fg = base.base05 })
many({ "CmpItemKindConstant", "CmpItemKindValue", "BlinkCmpKindConstant",
       "BlinkCmpKindProperty" }, { fg = c.sand })
many({ "WhichKey", "WhichKeyGroup", "WhichKeySeparator" }, { fg = c.orchid })
many({ "WhichKeyDesc", "NormalFloat" }, { fg = base.base04 })

-- Colours above are the point of this file; keep this last so a successful render
-- is visible from neovim itself.
vim.g.matugen_neovim_palette = base.base0D
