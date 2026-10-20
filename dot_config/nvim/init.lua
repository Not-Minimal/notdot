-- ==============================================================================
-- CORE SETTINGS
-- ==============================================================================
-- Disable netrw at the very start of your init.lua
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.g.mapleader = " "

-- Add local paths to PATH for formatters installed via pipx
local home = os.getenv("HOME") or ""
if home ~= "" then
	vim.env.PATH = home .. "/.local/bin:" .. vim.env.PATH
end

vim.o.number = true
vim.opt.relativenumber = true
vim.o.smartindent = true

vim.o.background = "dark"
vim.o.backup = false
vim.o.expandtab = true
vim.o.hlsearch = true
vim.o.incsearch = true
vim.o.number = true
vim.o.scrolloff = 8
vim.o.shiftwidth = 4
vim.o.showmode = false
vim.o.signcolumn = "yes"
vim.o.softtabstop = 4
vim.o.swapfile = false
vim.o.tabstop = 2
vim.o.termguicolors = true
vim.o.updatetime = 100
vim.o.winborder = "rounded"
vim.opt.title = true
vim.opt.autoindent = true
vim.opt.smartindent = true
vim.opt.backspace = { "start", "eol", "indent" }
vim.opt.path:append({ "**" }) -- Finding files - Search down into subfolders
vim.opt.wildignore:append({ "*/node_modules/*" })
vim.opt.splitbelow = true -- Put new windows below current
vim.opt.splitright = true -- Put new windows right of current
vim.opt.clipboard = "unnamedplus"
vim.keymap.set("v", "p", '"_dP') --Pegar sin perder lo que tenia copiado
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight when yanking (copying) text",

	group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),
	callback = function()
		vim.highlight.on_yank()
	end,
})

vim.opt.undofile = true

-- Detect Dockerfile as dockerfile filetype
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	pattern = { "Dockerfile*", "dockerfile*" },
	callback = function()
		vim.bo.filetype = "dockerfile"
	end,
})

-- Detect docker-compose files as yaml.docker-compose filetype for docker-compose LSP
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	pattern = { "docker-compose*.yml", "docker-compose*.yaml" },
	callback = function()
		vim.bo.filetype = "yaml.docker-compose"
	end,
})

-- ==============================================================================
-- KEYMAPS
-- ==============================================================================
--: Basic keymaps
-- Split window
vim.keymap.set("n", "qq", ":split<Return>", { noremap = true, silent = true })
vim.keymap.set("n", "sv", ":vsplit<Return>", { noremap = true, silent = true })
-- Global keymaps (window navigation and file explorer)
vim.keymap.set("n", "<C-h>", "<C-w>h", { noremap = true, silent = true })
vim.keymap.set("n", "<C-j>", "<C-w>j", { noremap = true, silent = true })
vim.keymap.set("n", "<C-k>", "<C-w>k", { noremap = true, silent = true })
vim.keymap.set("n", "<C-l>", "<C-w>l", { noremap = true, silent = true })

-- ==============================================================================
-- PLUGINS (MANAGEMENT)
-- ==============================================================================
-- Build hooks must be registered before vim.pack.add so they fire on install/update
vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if name == "fff.nvim" and (kind == "install" or kind == "update") then
			if not ev.data.active then
				vim.cmd.packadd("fff.nvim")
			end
			require("fff.download").download_or_build_binary()
		end
	end,
})

-- Plugins
vim.pack.add({
	{ src = "https://github.com/windwp/nvim-autopairs" },
	{ src = "https://github.com/nvim-lua/plenary.nvim" },
	{ src = "https://github.com/Saghen/blink.cmp", version = "v1.6.0" },
	{ src = "https://github.com/nvim-lualine/lualine.nvim" },
	{ src = "https://github.com/wakatime/vim-wakatime" },
	{ src = "https://github.com/ayu-theme/ayu-vim" },
	{ src = "https://github.com/mason-org/mason-lspconfig.nvim.git" },
	{ src = "https://github.com/mason-org/mason.nvim.git" },
	{ src = "https://github.com/neovim/nvim-lspconfig.git" },
	{ src = "https://github.com/nvim-tree/nvim-tree.lua" },
	{ src = "https://github.com/lewis6991/gitsigns.nvim" },
	{ src = "https://github.com/goolord/alpha-nvim" },
	{ src = "https://github.com/supermaven-inc/supermaven-nvim" },
	{ src = "https://github.com/sindrets/diffview.nvim" },
	{ src = "https://github.com/stevearc/conform.nvim" },
	{ src = "https://github.com/rcarriga/nvim-notify" },
	{ src = "https://github.com/folke/which-key.nvim" },
	{ src = "https://github.com/folke/noice.nvim" },
	{ src = "https://github.com/MunifTanjim/nui.nvim" },
	{ src = "https://github.com/stevearc/aerial.nvim" },
	{ src = "https://github.com/nvim-tree/nvim-web-devicons" },
	{ src = "https://github.com/AstroNvim/astrolsp" },
	{ src = "https://github.com/dmtrKovalenko/fff.nvim" },
	{ src = "https://github.com/ChmaraX/herdr-nvim" },
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },
	{ src = "https://github.com/windwp/nvim-ts-autotag" },
	{ src = "https://github.com/folke/lazydev.nvim" },
	{ src = "https://github.com/nvim-mini/mini.nvim" },
	{ src = "https://github.com/folke/trouble.nvim" },
	{ src = "https://github.com/b0o/SchemaStore.nvim" },
	{ src = "https://github.com/mfussenegger/nvim-lint" },
	{ src = "https://github.com/brenoprata10/nvim-highlight-colors" },
	{ src = "https://github.com/mfussenegger/nvim-dap" },
	{ src = "https://github.com/leoluz/nvim-dap-go" },
	{ src = "https://github.com/rcarriga/nvim-dap-ui" },
	{ src = "https://github.com/nvim-neotest/nvim-nio" },
	{ src = "https://github.com/nvim-neotest/neotest" },
	{ src = "https://github.com/fredrikaverpil/neotest-golang" },
	{ src = "https://github.com/MeanderingProgrammer/render-markdown.nvim" },
})

-- ==============================================================================
-- UI & APPEARANCE
-- ==============================================================================
-- Colorscheme (now handled by theme-config)
require("config.theme-config")

-- ==============================================================================
-- PLUGIN CONFIGURATIONS
-- ==============================================================================
-- Core utilities
require("config.blink-config")
require("config.supermaven-config")
require("config.conform-config")
require("config.which-key-config")
require("astrolsp").setup({
	features = {
		codelens = true,
		inlay_hints = false,
		inline_completion = true, -- aprovecha Neovim 0.12
		linked_editing_range = true,
		semantic_tokens = true,
	},
})

-- nvim-notify setup
require("notify").setup({
	merge_duplicates = false,
	render = "minimal",
	animation = {
		style = "slide",
	},
	top_down = false,
	timeout = 2000,
})
-- Noice setup
require("noice").setup({
	lsp = {
		override = {
			["vim.lsp.util.convert_input_to_markdown_lines"] = true,
			["vim.lsp.util.stylize_markdown"] = true,
			["cmp.entry.get_documentation"] = true,
		},
	},
	presets = {
		bottom_search = true,
		command_palette = true,
		long_message_to_split = true,
		inc_rename = false,
		lsp_doc_border = false,
	},
})

-- External configurations
require("config.autopairs-config")
-- Lualine setup
require("config.lualine-config")
-- Mason and LSP setup
require("config.lsp-config")
-- Nvim-tree setup
require("config.nvim-tree-config")
-- Enhanced Dashboard with more functionality
require("config.dashboard-config")
-- Gitsigns setup (git line changes)
require("config.gitsigns-config")
-- Git DiffView Config
require("config.diffview-config")
require("config.aerial-config")
require("config.treesitter-config")
require("config.lazydev-config")
require("config.mini-config")
require("config.trouble-config")
require("config.lint-config")
require("config.highlight-colors-config")
require("config.dap-config")
require("config.neotest-config")
require("config.fff-config")
require("config.render-markdown-config")
