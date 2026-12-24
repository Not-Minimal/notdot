-- Python Configuration
--
-- basedpyright (LSP)   : lsp-config.lua, detecta el .venv del proyecto
-- ruff                 : conform (formato) + nvim-lint (lint), instalado con Mason
-- venv-selector.nvim   : elegir el venv a mano cuando no se detecta solo
-- nvim-dap-python      : depurar con debugpy (instalado con Mason)
-- neotest-python       : tests con pytest (neotest-config.lua)
-- molten (jupyter)     : celdas `# %%` también en .py (jupyter-config.lua)
-- uv                   : <leader>pu… (preparar proyecto, add, remove, sync)

-- ------------------------------------------------------------------------------
-- venv-selector: :VenvSelect cambia el venv y reinicia basedpyright con él
-- ------------------------------------------------------------------------------
require("venv-selector").setup({
	options = {
		notify_user_on_venv_activation = true,
	},
})

-- ------------------------------------------------------------------------------
-- Debugger: el adaptador corre con el debugpy de Mason; el programa depurado usa
-- el Python del proyecto (VIRTUAL_ENV o .venv/venv en el directorio actual)
-- ------------------------------------------------------------------------------
local debugpy_python = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
require("dap-python").setup(vim.uv.fs_stat(debugpy_python) and debugpy_python or "python3")
require("dap-python").test_runner = "pytest"

-- ------------------------------------------------------------------------------
-- Ejecutar el archivo actual en un terminal abajo
-- ------------------------------------------------------------------------------
local function find_root(path)
	return vim.fs.root(path, { "pyproject.toml", "uv.lock", ".venv", "venv", "requirements.txt", ".git" })
end

-- Comando para ejecutar `file`: `uv run` en proyectos uv, si no el Python del venv
local function run_command(file)
	local root = find_root(file) or vim.fs.dirname(file)
	local is_uv = vim.uv.fs_stat(root .. "/uv.lock") or vim.uv.fs_stat(root .. "/pyproject.toml")
	if is_uv and vim.fn.executable("uv") == 1 then
		return root, { "uv", "run", "python", file }
	end
	for _, dir in ipairs({ ".venv", "venv", "env" }) do
		local py = root .. "/" .. dir .. "/bin/python"
		if vim.uv.fs_stat(py) then
			return root, { py, file }
		end
	end
	if vim.env.VIRTUAL_ENV then
		return root, { vim.env.VIRTUAL_ENV .. "/bin/python", file }
	end
	return root, { "python3", file }
end

local function run_file()
	local file = vim.api.nvim_buf_get_name(0)
	if file == "" then
		vim.notify("Guarda el archivo antes de ejecutarlo", vim.log.levels.WARN)
		return
	end
	vim.cmd("silent update")
	local root, cmd = run_command(file)
	vim.cmd("botright 15split")
	vim.cmd.enew()
	vim.fn.jobstart(cmd, { term = true, cwd = root })
	vim.bo.bufhidden = "wipe"
	vim.cmd.startinsert()
end

-- ------------------------------------------------------------------------------
-- uv: init / add / remove / sync en un terminal abajo
-- ------------------------------------------------------------------------------
-- Raíz del proyecto uv: la del buffer actual si tiene pyproject.toml, si no el cwd
local function uv_root()
	local file = vim.api.nvim_buf_get_name(0)
	return (file ~= "" and vim.fs.root(file, { "pyproject.toml", "uv.lock" })) or vim.fn.getcwd()
end

-- Tras crear o cambiar el .venv, basedpyright debe recargarse para ver los paquetes
-- (enable false/true para y vuelve a lanzar el servidor en los buffers abiertos,
-- recalculando la raíz y el .venv; :LspRestart no lo hacía)
local function restart_python_lsp()
	if #vim.lsp.get_clients({ name = "basedpyright" }) == 0 then
		return
	end
	vim.lsp.enable("basedpyright", false)
	vim.defer_fn(function()
		vim.lsp.enable("basedpyright", true)
	end, 500)
end

-- Ejecuta `cmd` en un terminal abajo; al terminar avisa y recarga basedpyright
local function term_run(cmd, cwd, label, on_success)
	vim.cmd("botright 15split")
	vim.cmd.enew()
	vim.fn.jobstart(cmd, {
		term = true,
		cwd = cwd,
		on_exit = function(_, code)
			vim.schedule(function()
				if code == 0 then
					vim.notify("✓ " .. label, vim.log.levels.INFO)
					restart_python_lsp()
					if on_success then
						on_success()
					end
				else
					vim.notify("✗ " .. label .. " (código " .. code .. ")", vim.log.levels.ERROR)
				end
			end)
		end,
	})
	vim.bo.bufhidden = "wipe"
end

local function uv(args, cwd, on_success)
	if vim.fn.executable("uv") == 0 then
		vim.notify("uv no está instalado (mise install uv)", vim.log.levels.ERROR)
		return
	end
	local cmd = vim.list_extend({ "uv" }, args)
	term_run(cmd, cwd, table.concat(cmd, " "), on_success)
end

-- Módulo -> nombre del paquete en PyPI, cuando no coinciden
local pypi_names = {
	sklearn = "scikit-learn",
	cv2 = "opencv-python",
	PIL = "pillow",
	yaml = "pyyaml",
	bs4 = "beautifulsoup4",
	dotenv = "python-dotenv",
	dateutil = "python-dateutil",
	attr = "attrs",
	jwt = "pyjwt",
	docx = "python-docx",
	pptx = "python-pptx",
	Crypto = "pycryptodome",
	serial = "pyserial",
	usb = "pyusb",
	magic = "python-magic",
	OpenGL = "pyopengl",
	gi = "pygobject",
	fitz = "pymupdf",
	skimage = "scikit-image",
	mpl_toolkits = "matplotlib",
	google = "protobuf",
}

-- Lee los imports del código (stdin) y devuelve los módulos de primer nivel que
-- no son de la librería estándar, ni del propio proyecto, ni están instalados
local find_missing_imports_py = [=[
import ast, importlib.util, pathlib, re, sys

src = sys.stdin.read()
root = pathlib.Path(sys.argv[1])
check_installed = sys.argv[2] == "1"
mods = set()
try:
    for node in ast.walk(ast.parse(src)):
        if isinstance(node, ast.Import):
            mods.update(a.name.split(".")[0] for a in node.names)
        elif isinstance(node, ast.ImportFrom) and node.level == 0 and node.module:
            mods.add(node.module.split(".")[0])
except SyntaxError:
    # p. ej. celdas con `!pip install ...`: leer los imports línea a línea
    for line in src.splitlines():
        m = re.match(r"\s*(?:from\s+(\w[\w.]*)\s+import|import\s+(\w[\w.]*))", line)
        if m:
            mods.add((m.group(1) or m.group(2)).split(".")[0])

for mod in sorted(mods):
    if mod in sys.stdlib_module_names or mod == "__future__":
        continue
    if (root / (mod + ".py")).exists() or (root / mod).is_dir() or (root / "src" / mod).is_dir():
        continue
    if check_installed and importlib.util.find_spec(mod) is not None:
        continue
    print(mod)
]=]

local function missing_imports(bufnr, root)
	local venv_py = root .. "/.venv/bin/python"
	local has_venv = vim.uv.fs_stat(venv_py) ~= nil
	local src = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n")
	local res = vim.system(
		{ has_venv and venv_py or "python3", "-c", find_missing_imports_py, root, has_venv and "1" or "0" },
		{ stdin = src, text = true }
	):wait()
	if res.code ~= 0 then
		vim.notify("No pude leer los imports:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
		return nil
	end
	local pkgs = {}
	for _, mod in ipairs(vim.split(vim.trim(res.stdout or ""), "\n", { trimempty = true })) do
		table.insert(pkgs, pypi_names[mod] or mod)
	end
	return pkgs, has_venv
end

-- <leader>pui: deja el proyecto listo para el archivo actual.
-- `uv init` solo si falta pyproject.toml, y `uv add` de los imports no instalados
local function uv_setup()
	if vim.fn.executable("uv") == 0 then
		vim.notify("uv no está instalado (mise install uv)", vim.log.levels.ERROR)
		return
	end
	local bufnr = vim.api.nvim_get_current_buf()
	local root = uv_root()
	local needs_init = not vim.uv.fs_stat(root .. "/pyproject.toml")
	local pkgs, has_venv = {}, false
	if vim.bo[bufnr].filetype == "python" then
		local found, venv = missing_imports(bufnr, root)
		if not found then
			return
		end
		pkgs, has_venv = found, venv
	end

	local steps = {}
	if needs_init then
		table.insert(steps, "uv init --no-workspace")
	end
	if #pkgs > 0 then
		table.insert(steps, "uv add " .. table.concat(vim.tbl_map(vim.fn.shellescape, pkgs), " "))
	elseif not has_venv then
		table.insert(steps, "uv sync") -- crea el .venv con lo que ya declara pyproject.toml
	end
	if #steps == 0 then
		vim.notify("✓ Proyecto listo: todos los imports están instalados", vim.log.levels.INFO)
		return
	end
	term_run({ "sh", "-c", table.concat(steps, " && ") }, root, table.concat(steps, " && "))
end

-- Pide paquetes separados por espacio (p. ej. "pulp pandas") y ejecuta `uv <args> ...`
local function uv_packages(args)
	vim.ui.input({ prompt = "uv " .. table.concat(args, " ") .. ": " }, function(input)
		if input and vim.trim(input) ~= "" then
			uv(vim.list_extend(vim.deepcopy(args), vim.split(vim.trim(input), "%s+")), uv_root())
		end
	end)
end

local map = vim.keymap.set
map("n", "<leader>pui", uv_setup, { desc = "uv: preparar proyecto (init si falta + instalar imports)" })
map("n", "<leader>pua", function()
	uv_packages({ "add" })
end, { desc = "uv add paquetes" })
map("n", "<leader>pud", function()
	uv_packages({ "add", "--dev" })
end, { desc = "uv add --dev paquetes" })
map("n", "<leader>pur", function()
	uv_packages({ "remove" })
end, { desc = "uv remove paquetes" })
map("n", "<leader>pus", function()
	uv({ "sync" }, uv_root())
end, { desc = "uv sync" })
map("n", "<leader>puk", function()
	uv({ "add", "ipykernel" }, uv_root())
end, { desc = "uv add ipykernel (para notebooks)" })

-- ------------------------------------------------------------------------------
-- Importar la palabra bajo el cursor (<leader>pi)
-- basedpyright ya auto-importa la librería estándar al completar (defaultdict,
-- Path...), pero no los paquetes instalados (pulp, pandas...). Esto lo cubre:
-- `np` -> `import numpy as np`, `pulp` -> `import pulp`; si no está instalado,
-- ofrece `uv add` y luego importa.
-- ------------------------------------------------------------------------------
-- Alias habituales: nombre en el código -> módulo
local import_aliases = {
	np = "numpy",
	pd = "pandas",
	pl = "polars",
	plt = "matplotlib.pyplot",
	mpl = "matplotlib",
	sns = "seaborn",
	lp = "pulp",
	nx = "networkx",
	sp = "scipy",
	tf = "tensorflow",
	px = "plotly.express",
	go = "plotly.graph_objects",
	dt = "datetime",
}

-- Python del proyecto del archivo actual (mismo criterio que run_command)
local function buffer_python()
	local file = vim.api.nvim_buf_get_name(0)
	local root = (file ~= "" and find_root(file)) or vim.fn.getcwd()
	for _, dir in ipairs({ ".venv", "venv", "env" }) do
		local py = root .. "/" .. dir .. "/bin/python"
		if vim.uv.fs_stat(py) then
			return py
		end
	end
	return vim.env.VIRTUAL_ENV and (vim.env.VIRTUAL_ENV .. "/bin/python") or "python3"
end

local function module_installed(module)
	local code = "import importlib.util, sys; sys.exit(0 if importlib.util.find_spec(sys.argv[1]) else 1)"
	local res = vim.system({ buffer_python(), "-c", code, module }):wait()
	return res.code == 0
end

-- Inserta la línea tras el último import de la cabecera; si no hay, tras el
-- shebang/comentarios iniciales y el docstring del módulo
local function add_import_line(bufnr, line)
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	for _, l in ipairs(lines) do
		if l == line then
			vim.notify("Ya está: " .. line, vim.log.levels.INFO)
			return
		end
	end
	local n, i = #lines, 1
	local function blank_or_comment(l)
		return l:match("^%s*$") or l:match("^#")
	end
	-- shebang, comentarios y líneas vacías iniciales
	while i <= n and blank_or_comment(lines[i]) do
		i = i + 1
	end
	local insert_at = 0
	-- docstring del módulo
	local quote = i <= n and (lines[i]:match('^[rRuU]?(""")') or lines[i]:match("^[rRuU]?(''')"))
	if quote then
		local rest = lines[i]:sub(lines[i]:find(quote, 1, true) + 3)
		while not rest:find(quote, 1, true) and i < n do
			i = i + 1
			rest = lines[i]
		end
		insert_at = i
		i = i + 1
	end
	-- bloque de imports (incluye `from x import (` en varias líneas)
	while i <= n do
		local l = lines[i]
		if l:match("^import ") or l:match("^from %S+ import") then
			if l:find("%(") and not l:find("%)") then
				while i < n and not lines[i]:find("%)") do
					i = i + 1
				end
			end
			insert_at = i
		elseif not blank_or_comment(l) then
			break
		end
		i = i + 1
	end
	vim.api.nvim_buf_set_lines(bufnr, insert_at, insert_at, false, { line })
	vim.notify("✓ " .. line, vim.log.levels.INFO)
end

local function import_word()
	local bufnr = vim.api.nvim_get_current_buf()
	local word = vim.fn.expand("<cword>")
	if word == "" or not word:match("^[%a_][%w_]*$") then
		return
	end
	local module = import_aliases[word] or word
	local line = module == word and ("import " .. word) or ("import " .. module .. " as " .. word)
	if module_installed(module) then
		add_import_line(bufnr, line)
		return
	end
	local top = module:match("^[^.]+")
	local package = pypi_names[top] or top
	vim.ui.select({ "Sí", "No" }, { prompt = "'" .. module .. "' no está instalado. ¿uv add " .. package .. "?" }, function(choice)
		if choice == "Sí" then
			uv({ "add", package }, uv_root(), function()
				if vim.api.nvim_buf_is_valid(bufnr) then
					add_import_line(bufnr, line)
				end
			end)
		end
	end)
end

-- ------------------------------------------------------------------------------
-- Keymaps (solo en buffers de Python)
-- ------------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("python-config", { clear = true }),
	pattern = "python",
	callback = function(ev)
		local map = function(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
		end
		map("n", "<leader>pr", run_file, "Python: run file")
		map("n", "<leader>pv", "<cmd>VenvSelect<CR>", "Python: select venv")
		map("n", "<leader>pi", import_word, "Python: importar palabra bajo el cursor")
		map("n", "<leader>pm", function()
			require("dap-python").test_method()
		end, "Python: debug test method")
		map("n", "<leader>pc", function()
			require("dap-python").test_class()
		end, "Python: debug test class")
		map("x", "<leader>ps", function()
			require("dap-python").debug_selection()
		end, "Python: debug selection")
	end,
})
