-- Edición y navegación: flash, grug-far, todo-comments, persistence

local map = vim.keymap.set

-- flash.nvim: saltar a cualquier lugar visible con etiquetas.
-- Usa S (no s) para no chocar con mini.surround (sa/sd/sr...).
-- También mejora f/F/t/T y muestra etiquetas en la búsqueda con /.
local flash = require("flash")
flash.setup({
	modes = {
		search = { enabled = true },
	},
})
map({ "n", "x", "o" }, "S", flash.jump, { desc = "Flash jump" })
map({ "n", "x", "o" }, "<leader>S", flash.treesitter, { desc = "Flash treesitter select" })
map("o", "r", flash.remote, { desc = "Flash remote" })

-- grug-far.nvim: buscar y reemplazar en todo el proyecto con vista previa
local grug = require("grug-far")
grug.setup({})
map("n", "<leader>sr", function()
	grug.open()
end, { desc = "Search & replace (project)" })
map({ "n", "x" }, "<leader>sW", function()
	grug.open({ prefills = { search = vim.fn.expand("<cword>") } })
end, { desc = "Replace word under cursor" })
map("n", "<leader>sF", function()
	grug.open({ prefills = { paths = vim.fn.expand("%") } })
end, { desc = "Search & replace (file)" })

-- todo-comments.nvim: resalta TODO/FIXME/HACK/NOTE y los lista en trouble
local todo = require("todo-comments")
todo.setup({})
map("n", "]t", todo.jump_next, { desc = "Next TODO" })
map("n", "[t", todo.jump_prev, { desc = "Previous TODO" })
map("n", "<leader>xt", "<Cmd>Trouble todo toggle<CR>", { desc = "TODOs (Trouble)" })
map("n", "<leader>st", "<Cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<CR>", { desc = "TODO/FIX/FIXME" })

-- persistence.nvim: guarda la sesión por carpeta al salir y la restaura a pedido
local persistence = require("persistence")
persistence.setup({})
map("n", "<leader>qs", persistence.load, { desc = "Restore session (cwd)" })
map("n", "<leader>qS", persistence.select, { desc = "Select session" })
map("n", "<leader>ql", function()
	persistence.load({ last = true })
end, { desc = "Restore last session" })
map("n", "<leader>qd", persistence.stop, { desc = "Don't save this session" })
