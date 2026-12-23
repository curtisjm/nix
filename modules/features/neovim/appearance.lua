local state = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/fleet"
local function apply()
  local path = state .. "/current/neovim.json"
  local theme = { colorscheme = "catppuccin-mocha" }
  if vim.fn.filereadable(path) == 1 then
    theme = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end
  vim.o.background = theme.mode or "dark"
  if theme.colorscheme == "tokyonight-moon" then
    require("tokyonight.colors").styles.moon = function()
      return vim.tbl_deep_extend("force", require("tokyonight.colors.moon"), theme.palette or {})
    end
    require("tokyonight").setup({
      style = "moon", cache = false,
      on_colors = function(colors)
        for key, value in pairs(theme.palette or {}) do
          colors[key] = type(value) == "table" and vim.tbl_deep_extend("force", colors[key] or {}, value) or value
        end
      end,
    })
  elseif theme.colorscheme == "everforest" then
    vim.g.everforest_background = theme.background
    vim.g.everforest_colors_override = theme.palette
  elseif theme.colorscheme == "gruvbox" then
    require("gruvbox").setup({ palette_overrides = theme.palette_overrides or {} })
  elseif theme.colorscheme == "catppuccin-mocha" and theme.palette then
    require("catppuccin").setup({ color_overrides = { mocha = theme.palette } })
  elseif theme.colorscheme == "rose-pine-main" then
    require("rose-pine").setup({ palette = { main = theme.palette } })
  elseif theme.colorscheme == "kanagawa-wave" then
    require("kanagawa").setup({ colors = { palette = theme.palette } })
  elseif theme.colorscheme == "onedark" then
    require("onedark").setup({ style = "dark", colors = theme.palette })
  elseif theme.colorscheme == "ayu-dark" then
    require("ayu").setup({ terminal = false, overrides = { Normal = theme.normal } })
  elseif theme.colorscheme == "flexoki-dark" then
    require("flexoki").setup({ highlight_groups = { Normal = theme.normal } })
  end
  vim.cmd.colorscheme(theme.colorscheme)
  if theme.colorscheme == "nord" then
    vim.api.nvim_set_hl(0, "Normal", theme.normal)
  end
  for name, hl in pairs(theme.highlights or {}) do
    vim.api.nvim_set_hl(0, name, hl)
  end
  if theme.transparent then
    for _, name in ipairs({
      "Normal", "NormalNC", "SignColumn", "FoldColumn", "LineNr",
      "EndOfBuffer", "WinSeparator",
    }) do
      local hl = vim.api.nvim_get_hl(0, { name = name, link = false, create = false })
      if hl.bg then
        hl.bg = nil
        vim.api.nvim_set_hl(0, name, hl)
      end
    end
    -- Snacks initializes on first use and otherwise inherits the floating window background.
    for _, name in ipairs({ "SnacksNormal", "SnacksNormalNC", "SnacksPicker", "SnacksPickerList" }) do
      vim.api.nvim_set_hl(0, name, { link = "Normal" })
    end
  end
  -- Some plugins leave the previous scheme's terminal colors in place.
  for i, color in ipairs(theme.ansi or {}) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end
end

local function load_theme()
  local ok, err = pcall(apply)
  if not ok then
    vim.cmd.colorscheme("catppuccin-mocha")
    error(err)
  end
end

local reloading = vim.fn.exists(":FleetTheme") == 2
vim.api.nvim_create_user_command("FleetTheme", load_theme, { force = true })
if reloading then
  load_theme()
  return
end
local ok, err = pcall(load_theme)
if not ok then vim.notify("Could not load fleet theme: " .. tostring(err), vim.log.levels.WARN) end

local function register()
  if vim.v.servername:sub(1, 1) ~= "/" then return end
  vim.fn.mkdir(state .. "/editors", "p", 448)
  local link = state .. "/editors/" .. vim.fn.getpid()
  vim.uv.fs_unlink(link)
  assert(vim.uv.fs_symlink(vim.v.servername, link))
  vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() vim.uv.fs_unlink(link) end })
end
local registered, failure = pcall(register)
if not registered then vim.notify("Live theme reload unavailable: " .. tostring(failure), vim.log.levels.WARN) end
