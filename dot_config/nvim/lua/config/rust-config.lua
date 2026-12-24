-- Rust: rustaceanvim (LSP, runnables, tests y debug) + crates.nvim (Cargo.toml)
-- rust-analyzer, rustfmt y clippy vienen de rustup, así siguen la versión del compilador.
-- No habilites rust_analyzer en lspconfig/Mason: rustaceanvim ya lo arranca.

vim.g.rustaceanvim = {
	server = {
		capabilities = require("blink.cmp").get_lsp_capabilities(),
		default_settings = {
			["rust-analyzer"] = {
				check = { command = "clippy" },
				cargo = { buildScripts = { enable = true } },
				procMacro = { enable = true },
				assist = {
					importGranularity = "module",
					importPrefix = "crate",
				},
				inlayHints = {
					chainingHints = { enable = true },
					parameterHints = { enable = true },
					typeHints = { enable = true },
				},
			},
		},
	},
}

-- Atajos de rustaceanvim (solo en buffers con rust-analyzer)
vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client or client.name ~= "rust-analyzer" then
			return
		end
		local function map(lhs, cmd, desc)
			vim.keymap.set("n", lhs, function()
				vim.cmd.RustLsp(cmd)
			end, { buffer = ev.buf, desc = desc })
		end
		map("<leader>rr", "runnables", "Runnables")
		map("<leader>rt", "testables", "Testables")
		map("<leader>rd", "debuggables", "Debuggables")
		map("<leader>re", "explainError", "Explain error")
		map("<leader>rD", "renderDiagnostic", "Render diagnostic")
		map("<leader>rc", "openCargo", "Open Cargo.toml")
		map("<leader>rm", "expandMacro", "Expand macro")
		map("<leader>ra", "codeAction", "Code actions (grouped)")
	end,
})

-- crates.nvim: versiones, actualizaciones y completado de crates en Cargo.toml
-- (su LSP en proceso alimenta a blink.cmp, hover y code actions)
local crates = require("crates")
crates.setup({
	lsp = {
		enabled = true,
		actions = true,
		completion = true,
		hover = true,
	},
	completion = {
		crates = { enabled = true },
	},
})

vim.api.nvim_create_autocmd("BufRead", {
	pattern = "Cargo.toml",
	callback = function(ev)
		local function map(lhs, fn, desc)
			vim.keymap.set("n", lhs, fn, { buffer = ev.buf, desc = desc })
		end
		map("<leader>rU", crates.upgrade_all_crates, "Upgrade all crates")
		map("<leader>ru", crates.upgrade_crate, "Upgrade crate")
		map("<leader>ri", crates.show_crate_popup, "Crate info")
		map("<leader>rf", crates.show_features_popup, "Crate features")
	end,
})
