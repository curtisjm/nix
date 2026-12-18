local state = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/fleet"
local function apply()
  local path = state .. "/current/neovim.json"
  local theme = { colorscheme = "catppuccin-mocha" }
  if vim.fn.filereadable(path) == 1 then
    theme = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end
  vim.o.background = "dark"
  if theme.colorscheme == "tokyonight-moon" then
    require("tokyonight").setup({
      style = "moon", cache = false,
      on_colors = function(c)
        for key, value in pairs(theme.palette or {}) do
          c[key] = value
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

vim.api.nvim_create_user_command("FleetTheme", apply, {})
local ok, err = pcall(apply)
if not ok then
  vim.cmd.colorscheme("catppuccin-mocha")
  vim.notify("Could not load fleet theme: " .. tostring(err), vim.log.levels.WARN)
end
if vim.v.servername:sub(1, 1) == "/" then
  vim.fn.mkdir(state .. "/editors", "p", 448)
  local link = state .. "/editors/" .. vim.fn.getpid()
  vim.uv.fs_unlink(link)
  assert(vim.uv.fs_symlink(vim.v.servername, link))
  vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() vim.uv.fs_unlink(link) end })
end
