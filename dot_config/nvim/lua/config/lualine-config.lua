local lualine = require('lualine')

-- Colores tomados de la paleta de Everforest (se adaptan a light/dark)
local function get_colors()
  local ok, p = pcall(vim.fn['everforest#get_palette'], vim.g.everforest_background or 'medium', {})
  if not ok or type(p) ~= 'table' then
    p = {
      bg_dim = { '#232a2e' }, fg = { '#d3c6aa' }, yellow = { '#dbbc7f' }, aqua = { '#83c092' },
      bg0 = { '#2d353b' }, green = { '#a7c080' }, orange = { '#e69875' }, purple = { '#d699b6' },
      red = { '#e67e80' }, blue = { '#7fbbb3' },
      bg1 = { '#343f44' }, bg2 = { '#3d484d' }, grey1 = { '#859289' },
    }
  end
  return {
    bg       = p.bg_dim[1],
    fg       = p.fg[1],
    yellow   = p.yellow[1],
    cyan     = p.aqua[1],
    darkblue = p.bg0[1],
    green    = p.green[1],
    orange   = p.orange[1],
    violet   = p.purple[1],
    magenta  = p.red[1],
    blue     = p.blue[1],
    red      = p.red[1],
    bg1      = p.bg1[1],
    bg2      = p.bg2[1],
    grey     = p.grey1[1],
  }
end

local function setup()
local colors = get_colors()

local conditions = {
  buffer_not_empty = function()
    return vim.fn.empty(vim.fn.expand('%:t')) ~= 1
  end,
  hide_in_width = function()
    return vim.fn.winwidth(0) > 80
  end,
  check_git_workspace = function()
    local filepath = vim.fn.expand('%:p:h')
    local gitdir = vim.fn.finddir('.git', filepath .. ';')
    return gitdir and #gitdir > 0 and #gitdir < #filepath
  end,
}

-- Config
local config = {
  options = {
    -- Disable sections and component separators
    component_separators = '',
    section_separators = '',
    theme = {
      -- We are going to use lualine_c an lualine_x as left and
      -- right section. Both are highlighted by c theme .  So we
      -- are just setting default looks o statusline
      normal = { c = { fg = colors.fg, bg = colors.bg } },
      inactive = { c = { fg = colors.fg, bg = colors.bg } },
    },
  },
  sections = {
    -- these are to remove the defaults
    lualine_a = {},
    lualine_b = {},
    lualine_y = {},
    lualine_z = {},
    -- These will be filled later
    lualine_c = {},
    lualine_x = {"aerial"},
  },
  inactive_sections = {
    -- these are to remove the defaults
    lualine_a = {},
    lualine_b = {},
    lualine_y = {},
    lualine_z = {},
    lualine_c = {},
    lualine_x = {},
  },
  -- Tabline (arriba): buffers abiertos a la izquierda, tabs a la derecha
  tabline = {
    lualine_c = {
      {
        function()
          return '▊'
        end,
        color = { fg = colors.blue },
        padding = { left = 0, right = 1 },
      },
      {
        'buffers',
        show_filename_only = true,
        hide_filename_extension = false,
        show_modified_status = true,
        mode = 0, -- solo nombre
        max_length = vim.o.columns * 4 / 5,
        filetype_names = {
          NvimTree = 'Explorer',
          alpha = 'Dashboard',
          trouble = 'Trouble',
          aerial = 'Outline',
        },
        symbols = { modified = ' ●', alternate_file = '', directory = '' },
        buffers_color = {
          active = { fg = colors.fg, bg = colors.bg2, gui = 'bold' },
          inactive = { fg = colors.grey, bg = colors.bg },
        },
        padding = { left = 1, right = 1 },
      },
    },
    lualine_x = {
      {
        'tabs',
        mode = 0, -- solo número de tab
        cond = function()
          return vim.fn.tabpagenr('$') > 1
        end,
        tabs_color = {
          active = { fg = colors.bg, bg = colors.green, gui = 'bold' },
          inactive = { fg = colors.grey, bg = colors.bg1 },
        },
      },
      {
        function()
          return '▊'
        end,
        color = { fg = colors.blue },
        padding = { left = 1, right = 0 },
      },
    },
  },
}

-- Inserts a component in lualine_c at left section
local function ins_left(component)
  table.insert(config.sections.lualine_c, component)
end

-- Inserts a component in lualine_x at right section
local function ins_right(component)
  table.insert(config.sections.lualine_x, component)
end

ins_left {
  function()
    return '▊'
  end,
  color = { fg = colors.blue }, -- Sets highlighting of component
  padding = { left = 0, right = 1 }, -- We don't need space before this
}

ins_left {
  -- mode component
  function()
    return ''
  end,
  color = function()
    -- auto change color according to neovims mode
    local mode_color = {
      n = colors.red,
      i = colors.green,
      v = colors.blue,
      [''] = colors.blue,
      V = colors.blue,
      c = colors.magenta,
      no = colors.red,
      s = colors.orange,
      S = colors.orange,
      [''] = colors.orange,
      ic = colors.yellow,
      R = colors.violet,
      Rv = colors.violet,
      cv = colors.red,
      ce = colors.red,
      r = colors.cyan,
      rm = colors.cyan,
      ['r?'] = colors.cyan,
      ['!'] = colors.red,
      t = colors.red,
    }
    return { fg = mode_color[vim.fn.mode()] }
  end,
  padding = { right = 1 },
}

ins_left {
  -- filesize component
  'filesize',
  cond = conditions.buffer_not_empty,
}

ins_left {
  'filename',
  cond = conditions.buffer_not_empty,
  color = { fg = colors.magenta, gui = 'bold' },
}

ins_left {
  -- Grabación de macros (con cmdheight=0 no se ve en la línea de comandos)
  function()
    local reg = vim.fn.reg_recording()
    return reg ~= '' and ('󰑋 @' .. reg) or ''
  end,
  cond = function()
    return vim.fn.reg_recording() ~= ''
  end,
  color = { fg = colors.orange, gui = 'bold' },
}

ins_left { 'location' }

ins_left { 'progress', color = { fg = colors.fg, gui = 'bold' } }

ins_left {
  'diagnostics',
  sources = { 'nvim_diagnostic' },
  symbols = { error = ' ', warn = ' ', info = ' ' },
  diagnostics_color = {
    error = { fg = colors.red },
    warn = { fg = colors.yellow },
    info = { fg = colors.cyan },
  },
}

-- Insert mid section. You can make any number of sections in neovim :)
-- for lualine it's any number greater then 2
ins_left {
  function()
    return '%='
  end,
}

ins_left {
  -- Lsp server name with language icon
  function()
    local msg = 'No Active Lsp'
    local buf_ft = vim.api.nvim_get_option_value('filetype', { buf = 0 })
    local clients = vim.lsp.get_clients({ bufnr = 0 })
    if next(clients) == nil then
      return msg
    end

    -- Get the name of the first attached LSP
    local lsp_names = {}
    for _, client in ipairs(clients) do
      table.insert(lsp_names, client.name)
    end

    if #lsp_names == 0 then
      return msg
    end

    local lsp_name = table.concat(lsp_names, ', ')

    -- Fetch the correct icon based on the filetype
    local icon, _ = require('nvim-web-devicons').get_icon_by_filetype(buf_ft)
    if icon then
      return icon .. ' ' .. lsp_name
    end

    -- Fallback icon if the language has no specific icon
    return '  ' .. lsp_name
  end,
  color = { fg = colors.fg, gui = 'bold' },
}

-- Add components to right sections
ins_right {
  'o:encoding', -- option component same as &encoding in viml
  fmt = string.upper, -- I'm not sure why it's upper case either ;)
  cond = conditions.hide_in_width,
  color = { fg = colors.green, gui = 'bold' },
}

ins_right {
  'fileformat',
  fmt = string.upper,
  icons_enabled = false, -- I think icons are cool but Eviline doesn't have them. sigh
  color = { fg = colors.green, gui = 'bold' },
}

ins_right {
  'branch',
  icon = '',
  color = { fg = colors.violet, gui = 'bold' },
}

ins_right {
  'diff',
  -- Is it me or the symbol for modified us really weird
  symbols = { added = ' ', modified = '󰝤 ', removed = ' ' },
  diff_color = {
    added = { fg = colors.green },
    modified = { fg = colors.orange },
    removed = { fg = colors.red },
  },
  cond = conditions.hide_in_width,
}

ins_right {
  function()
    return os.date('%H:%M')
  end,
  icon = '',
  color = { fg = colors.cyan, gui = 'bold' },
  padding = { left = 1, right = 1 },
}

ins_right {
  function()
    return '▊'
  end,
  color = { fg = colors.blue },
  padding = { left = 1 },
}

-- Now don't forget to initialize lualine
lualine.setup(config)
end

setup()

-- Refrescar al empezar/terminar de grabar una macro
vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
  group = vim.api.nvim_create_augroup('LualineRecording', { clear = true }),
  callback = function()
    vim.schedule(function()
      lualine.refresh({ place = { 'statusline' } })
    end)
  end,
})

-- Re-aplicar colores cuando cambia el tema (p. ej. al pasar de light a dark)
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('LualineEverforest', { clear = true }),
  callback = setup,
})
