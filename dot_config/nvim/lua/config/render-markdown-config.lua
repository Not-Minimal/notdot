-- render-markdown.nvim Configuration
-- Renders markdown inside the buffer (headings, tables, checkboxes, code blocks).
-- The line under the cursor and insert mode show the raw text

require("render-markdown").setup({
	completions = { blink = { enabled = true } },
})

vim.keymap.set("n", "<leader>mp", "<cmd>RenderMarkdown toggle<CR>", { desc = "Toggle markdown preview" })
