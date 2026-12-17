{
  flake.modules.generic.neovim =
    { pkgs, ... }:
    {
      extraPlugins = with pkgs.vimPlugins; [
        tokyonight-nvim
        catppuccin-nvim
        gruvbox-nvim
        rose-pine
        kanagawa-nvim
        nord-nvim
        neovim-ayu
        everforest
        onedark-nvim
        (pkgs.vimUtils.buildVimPlugin {
          pname = "flexoki-neovim";
          version = "unstable-c3e2251";
          src = pkgs.fetchFromGitHub {
            owner = "kepano";
            repo = "flexoki-neovim";
            rev = "c3e2251e813d29d885a7cbbe9808a7af234d845d";
            hash = "sha256-TlBP99MBAT/H0Uut1MF8SnIDoeetcdHLKrWal2oO2Ug=";
          };
        })
      ];
      extraConfigLuaPre = ''
        do
          local state = vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")
          local path = state .. "/fleet/current/neovim.json"
          local function load_theme()
            local theme = { colorscheme = "catppuccin-mocha" }
            if vim.fn.filereadable(path) == 1 then
              theme = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
            end
            vim.o.background = "dark"
            if theme.colorscheme == "gruvbox" then
              require("gruvbox").setup({ palette_overrides = theme.palette_overrides or {} })
            end
            vim.cmd.colorscheme(theme.colorscheme)
          end
          local function apply()
            local ok, err = pcall(load_theme)
            if not ok then
              vim.cmd.colorscheme("catppuccin-mocha")
              vim.notify("Could not load fleet theme: " .. tostring(err), vim.log.levels.WARN)
            end
          end
          vim.api.nvim_create_user_command("FleetTheme", apply, {})
          apply()
        end
      '';
    };
}
