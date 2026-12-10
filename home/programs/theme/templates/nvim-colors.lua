-- matugen's own base16 accents are sampled from the image, so a dark,
-- low-chroma wallpaper yields accents as dark as the background. The Material
-- roles are tuned for contrast against a dark surface, so base16 is built from
-- those instead.
require('base16-colorscheme').setup({
  base00 = "{{colors.surface.default.hex}}",
  base01 = "{{colors.surface_container.default.hex}}",
  base02 = "{{colors.surface_container_highest.default.hex}}",
  base03 = "{{colors.outline.default.hex}}",
  base04 = "{{colors.on_surface_variant.default.hex}}",
  base05 = "{{colors.on_surface.default.hex}}",
  base06 = "{{colors.secondary_fixed.default.hex}}",
  base07 = "{{colors.primary_fixed.default.hex}}",

  base08 = "{{colors.error.default.hex}}",
  base09 = "{{colors.primary_fixed.default.hex}}",
  base0A = "{{colors.secondary.default.hex}}",
  base0B = "{{colors.tertiary.default.hex}}",
  base0C = "{{colors.tertiary_fixed.default.hex}}",
  base0D = "{{colors.primary.default.hex}}",
  base0E = "{{colors.secondary_fixed.default.hex}}",
  base0F = "{{colors.on_surface_variant.default.hex}}",
})

local function set_hl_multiple(groups, value)
  for _, group in pairs(groups) do
    vim.api.nvim_set_hl(0, group, value)
  end
end

vim.api.nvim_set_hl(0, 'Visual', {
  bg = '{{colors.primary_container.default.hex}}',
  fg = '{{colors.on_primary_container.default.hex}}',
})

set_hl_multiple({ 'Comment', '@comment' }, {
  fg = '{{colors.outline.default.hex}}',
  italic = true,
})

-- Transparent so the terminal's own background shows through.
set_hl_multiple({ 'Normal', 'NormalFloat', 'SignColumn' }, {
  fg = '{{colors.on_surface.default.hex}}',
  bg = 'none',
})
vim.api.nvim_set_hl(0, 'CursorLine', { bg = 'none' })
