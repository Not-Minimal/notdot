-- Jupyter notebooks (.ipynb) Configuration
--
-- jupytext.nvim : opens .ipynb as Python with `# %%` cell markers and writes
--                 the notebook back to JSON on save (needs the `jupytext` CLI)
-- molten-nvim   : runs code in a Jupyter kernel and shows output inline
-- image.nvim    : renders plots/images in Ghostty (kitty graphics protocol)
--
-- Python deps live in ~/.local/share/nvim/molten-venv (see python3_host_prog in init.lua).
-- For a project venv, install `ipykernel` in it and register it as a kernel:
--   python -m ipykernel install --user --name <project>

-- ------------------------------------------------------------------------------
-- image.nvim
-- ------------------------------------------------------------------------------
require("image").setup({
	backend = "kitty", -- Ghostty speaks the kitty graphics protocol
	processor = "magick_cli",
	integrations = {
		markdown = { enabled = false }, -- only used for molten output
	},
	max_width = 100,
	max_height = 12,
	max_height_window_percentage = math.huge,
	max_width_window_percentage = math.huge,
	window_overlap_clear_enabled = true,
	window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
})

-- ------------------------------------------------------------------------------
-- molten-nvim (options must be set before the plugin initializes)
-- ------------------------------------------------------------------------------
vim.g.molten_image_provider = "image.nvim"
vim.g.molten_output_win_max_height = 20
vim.g.molten_auto_open_output = false -- output shown as virtual text below the cell
vim.g.molten_virt_text_output = true
vim.g.molten_virt_lines_off_by_1 = true -- output after the cell, not on its last line
vim.g.molten_wrap_output = true
vim.g.molten_enter_output_behavior = "open_and_enter"

-- ------------------------------------------------------------------------------
-- jupytext.nvim
-- ------------------------------------------------------------------------------
require("jupytext").setup({
	style = "hydrogen", -- `# %%` cells, plain Python so basedpyright/ruff work
	output_extension = "auto",
	force_ft = nil,
})

-- ------------------------------------------------------------------------------
-- Cell helpers (cells are delimited by `# %%` lines)
-- ------------------------------------------------------------------------------
local CELL_PATTERN = "^# %%"

local function cell_bounds()
	local cur = vim.api.nvim_win_get_cursor(0)[1]
	local last = vim.api.nvim_buf_line_count(0)
	local start, finish = 1, last
	for l = cur, 1, -1 do
		if vim.fn.getline(l):match(CELL_PATTERN) then
			start = l
			break
		end
	end
	for l = cur + 1, last do
		if vim.fn.getline(l):match(CELL_PATTERN) then
			finish = l - 1
			break
		end
	end
	return start, finish
end

local function goto_cell(dir)
	local flags = dir > 0 and "W" or "bW"
	if dir < 0 then
		-- skip the marker of the current cell
		local start = cell_bounds()
		vim.api.nvim_win_set_cursor(0, { start, 0 })
	end
	if vim.fn.search(CELL_PATTERN, flags) == 0 then
		return false
	end
	-- land on the first line of code, below the marker
	local l = vim.api.nvim_win_get_cursor(0)[1]
	if l < vim.api.nvim_buf_line_count(0) then
		vim.api.nvim_win_set_cursor(0, { l + 1, 0 })
	end
	return true
end

-- true when the range holds something besides comments and blank lines
-- (skips the jupytext header and markdown cells)
local function has_code(start, finish)
	for _, line in ipairs(vim.api.nvim_buf_get_lines(0, start - 1, finish, false)) do
		if not line:match("^%s*$") and not line:match("^%s*#") then
			return true
		end
	end
	return false
end

local function run_cell()
	local start, finish = cell_bounds()
	if vim.fn.getline(start):match(CELL_PATTERN) then
		start = start + 1 -- don't send the marker line
	end
	if start <= finish and has_code(start, finish) then
		vim.fn.MoltenEvaluateRange(start, finish)
	end
end

local function run_all()
	local last = vim.api.nvim_buf_line_count(0)
	local start = 1
	for l = 1, last + 1 do
		local line = l <= last and vim.fn.getline(l) or "# %%"
		if line:match(CELL_PATTERN) then
			if l > start and has_code(start, l - 1) then
				vim.fn.MoltenEvaluateRange(start, l - 1)
			end
			start = l + 1
		end
	end
end

local function insert_cell(kind)
	local _, finish = cell_bounds()
	local marker = kind == "markdown" and "# %% [markdown]" or "# %%"
	vim.api.nvim_buf_set_lines(0, finish, finish, false, { "", marker, "" })
	vim.api.nvim_win_set_cursor(0, { finish + 3, 0 })
	vim.cmd("startinsert")
end

-- Initialize the kernel for the buffer, picking the notebook's kernel when present
local function init_kernel()
	local ok, meta = pcall(function()
		local path = vim.api.nvim_buf_get_name(0)
		local f = io.open(path, "r")
		if not f then
			return nil
		end
		local content = f:read("*a")
		f:close()
		return vim.json.decode(content).metadata
	end)
	local kernel = ok and meta and meta.kernelspec and meta.kernelspec.name
	if kernel and vim.tbl_contains(vim.fn.MoltenAvailableKernels(), kernel) then
		vim.cmd("MoltenInit " .. kernel)
	else
		vim.cmd("MoltenInit") -- opens a picker
	end
end

-- ------------------------------------------------------------------------------
-- Keymaps (only in notebook buffers)
-- ------------------------------------------------------------------------------
local group = vim.api.nvim_create_augroup("jupyter-notebook", { clear = true })

vim.api.nvim_create_autocmd("BufEnter", {
	group = group,
	-- también en .py: celdas `# %%` ejecutadas con molten (como en PyCharm/VS Code)
	pattern = { "*.ipynb", "*.py" },
	callback = function(ev)
		if vim.b[ev.buf].jupyter_keymaps then
			return
		end
		vim.b[ev.buf].jupyter_keymaps = true
		local map = function(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
		end

		map("n", "<leader>ji", init_kernel, "Jupyter: start kernel")
		map("n", "<leader>jr", run_cell, "Jupyter: run cell")
		map("n", "<leader>jn", function()
			run_cell()
			goto_cell(1)
		end, "Jupyter: run cell and go to next")
		map("n", "<leader>ja", run_all, "Jupyter: run all cells")
		map("n", "<leader>jl", "<cmd>MoltenEvaluateLine<CR>", "Jupyter: run line")
		map("v", "<leader>jr", ":<C-u>MoltenEvaluateVisual<CR>gv<Esc>", "Jupyter: run selection")
		map("n", "<leader>jR", "<cmd>MoltenReevaluateCell<CR>", "Jupyter: re-run cell")
		map("n", "<leader>jo", "<cmd>noautocmd MoltenEnterOutput<CR>", "Jupyter: open/enter output")
		map("n", "<leader>jh", "<cmd>MoltenHideOutput<CR>", "Jupyter: hide output")
		map("n", "<leader>jd", "<cmd>MoltenDelete<CR>", "Jupyter: delete cell output")
		map("n", "<leader>jx", "<cmd>MoltenInterrupt<CR>", "Jupyter: interrupt kernel")
		map("n", "<leader>jk", "<cmd>MoltenRestart!<CR>", "Jupyter: restart kernel")
		map("n", "<leader>jI", "<cmd>MoltenImportOutput<CR>", "Jupyter: import outputs from .ipynb")
		map("n", "<leader>jE", "<cmd>MoltenExportOutput!<CR>", "Jupyter: export outputs to .ipynb")
		map("n", "<leader>jb", "<cmd>MoltenOpenInBrowser<CR>", "Jupyter: open output in browser")
		map("n", "<leader>jc", function()
			insert_cell("code")
		end, "Jupyter: new code cell below")
		map("n", "<leader>jm", function()
			insert_cell("markdown")
		end, "Jupyter: new markdown cell below")
		map("n", "]j", function()
			goto_cell(1)
		end, "Next cell")
		map("n", "[j", function()
			goto_cell(-1)
		end, "Previous cell")
	end,
})

-- Keep outputs in the .ipynb: after jupytext writes the code, molten writes the outputs
vim.api.nvim_create_autocmd("BufWritePost", {
	group = group,
	pattern = "*.ipynb",
	callback = function()
		local ok, kernels = pcall(vim.fn.MoltenRunningKernels, true)
		if ok and kernels and #kernels > 0 then
			vim.cmd("MoltenExportOutput!")
		end
	end,
})
