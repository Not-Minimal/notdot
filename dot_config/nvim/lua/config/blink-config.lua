require("blink.cmp").setup({
    -- Configuramos las teclas para que se sientan naturales
    keymap = {
        preset = 'none', -- Desactivamos el preset para evitar conflictos
        ['<CR>'] = { 'accept', 'fallback' },
        ['<Tab>'] = { 'select_next', 'fallback' },
        ['<S-Tab>'] = { 'select_prev', 'fallback' },
        ['<Up>'] = { 'select_prev', 'fallback' },
        ['<Down>'] = { 'select_next', 'fallback' },
    },

    appearance = {
        nerd_font_variant = 'mono'
    },

    completion = {
        -- 1. PARÉNTESIS AUTOMÁTICOS
        accept = {
            auto_brackets = { enabled = true },
        },
        -- 2. PRESELECCIÓN (Esto hace que la primera sugerencia esté marcada)
        list = {
            selection = {
                preselect = true,
                auto_insert = true
            }
        },
        documentation = { auto_show = true },
        ghost_text = { enabled = true }, -- Opcional: te muestra el texto tenue
    },

    -- 3. FIRMA DE FUNCIONES: muestra los parámetros mientras escribes `LpProblem(`
    signature = {
        enabled = true,
        window = { show_documentation = true },
    },

    sources = {
        default = { 'lazydev', 'lsp', 'path', 'snippets', 'buffer' },
        providers = {
            -- Neovim API & plugin completions when editing Lua config
            lazydev = {
                name = 'LazyDev',
                module = 'lazydev.integrations.blink',
                score_offset = 100,
            },
            -- El LSP (métodos, atributos, variables con tipo) va por delante de
            -- snippets y palabras sueltas del buffer
            snippets = { score_offset = -3 },
            buffer = { score_offset = -5 },
        },
    },

    fuzzy = { implementation = "prefer_rust" }
})
