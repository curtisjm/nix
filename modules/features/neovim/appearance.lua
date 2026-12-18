local state = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/fleet"
local function apply()
  local path = state .. "/current/neovim.json"
  local theme = { colorscheme = "catppuccin-mocha" }
  if vim.fn.filereadable(path) == 1 then
    theme = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end
  vim.o.background = "dark"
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
  end
  vim.cmd.colorscheme(theme.colorscheme)
end

local function load_theme()
  local ok, err = pcall(apply)
  if not ok then
    vim.cmd.colorscheme("catppuccin-mocha")
    error(err)
  end
end

vim.api.nvim_create_user_command("FleetTheme", load_theme, {})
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
