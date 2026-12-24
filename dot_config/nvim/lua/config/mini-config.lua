-- Mini.nvim Configuration
-- mini.ai: extended a/i textobjects | mini.surround: add/delete/replace surroundings

local ai = require("mini.ai")
ai.setup({
	n_lines = 500,
	custom_textobjects = {
		-- Treesitter based (needs nvim-treesitter-textobjects queries)
		f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
		c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
		o = ai.gen_spec.treesitter({
			a = { "@block.outer", "@conditional.outer", "@loop.outer" },
			i = { "@block.inner", "@conditional.inner", "@loop.inner" },
		}),
	},
})

-- Default mappings: sa (add), sd (delete), sr (replace), sf/sF (find), sh (highlight)
require("mini.surround").setup()

-- mini.pick: ventana flotante centrada (buffers, mismo estilo que fff)
local pick = require("mini.pick")
pick.setup({
	window = {
		config = function()
			local height = math.floor(0.6 * vim.o.lines)
			local width = math.floor(0.6 * vim.o.columns)
			return {
				anchor = "NW",
				height = height,
				width = width,
				row = math.floor(0.5 * (vim.o.lines - height)),
				col = math.floor(0.5 * (vim.o.columns - width)),
			}
		end,
	},
})

-- Buffers abiertos: <CR> abre, <C-d> cierra el buffer seleccionado
local function buffers()
	pick.builtin.buffers({ include_current = true }, {
		mappings = {
			delete_buffer = {
				char = "<C-d>",
				func = function()
					local match = pick.get_picker_matches().current
					if not match then
						return
					end
					if pcall(vim.cmd.bdelete, match.bufnr) then
						local items = vim.tbl_filter(function(item)
							return item.bufnr ~= match.bufnr
						end, pick.get_picker_items())
						pick.set_picker_items(items)
					end
				end,
			},
		},
	})
end

vim.keymap.set("n", "<S-Tab>", buffers, { desc = "Open buffers" })
vim.keymap.set("n", "<leader>fb", buffers, { desc = "Buffers" })

return { buffers = buffers }
