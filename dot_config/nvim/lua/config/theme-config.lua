-- Theme & Color Scheme Configuration
-- Everforest (https://github.com/sainnhe/everforest)
--
-- Light/dark automático: no se fija 'background'. Neovim lo detecta desde
-- la terminal al iniciar (OSC 11) y Ghostty avisa los cambios del sistema
-- (modo 2031), así que 'background' cambia solo y el colorscheme se recarga.

vim.o.termguicolors = true
vim.g.everforest_background = "medium" -- hard | medium | soft
vim.g.everforest_better_performance = 1
vim.g.everforest_enable_italic = 1

vim.cmd.colorscheme("everforest")

-- Note: Lualine theme is configured separately in lualine-config.lua
