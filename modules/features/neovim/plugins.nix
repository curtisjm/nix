{
  flake.modules.generic.neovim =
    { pkgs, ... }:
    {
      dependencies.git.packageFallback = true;
      # Harpoon creates its own directory but expects the parent on first launch.
      extraConfigLuaPre = ''vim.fn.mkdir(vim.fn.stdpath("data"), "p")'';
      extraPackagesAfter = [
        pkgs.fd
        pkgs.ripgrep
      ]
      ++ pkgs.lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.wl-clipboard;
      plugins = {
        web-devicons.enable = true;
        gitsigns.enable = true;
        lualine.enable = true;
        which-key.enable = true;
        persistence.enable = true;
        treesitter-context.enable = true;
        blink-cmp = {
          enable = true;
          settings = {
            keymap.preset = "enter";
            completion.documentation.auto_show = true;
          };
        };
        harpoon = {
          enable = true;
          settings = {
            settings.save_on_toggle = true;
            menu.width.__raw = "vim.api.nvim_win_get_width(0) - 4";
          };
        };
        mini-surround = {
          enable = true;
          settings.mappings = {
            add = "gsa";
            delete = "gsd";
            find = "gsf";
            find_left = "gsF";
            highlight = "gsh";
            replace = "gsr";
          };
        };
        snacks = {
          enable = true;
          settings = {
            explorer.enabled = true;
            picker.enabled = true;
            indent.enabled = true;
            notifier.enabled = true;
            dashboard = {
              enabled = true;
              sections = [
                {
                  section = "keys";
                  gap = 1;
                }
              ];
              preset.keys.__raw = ''
                {
                  { icon = " ", key = "f", desc = "Find File", action = "<leader>ff" },
                  { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
                  { icon = " ", key = "r", desc = "Recent Files", action = "<leader>fr" },
                  { icon = " ", key = "g", desc = "Find Text", action = "<leader>sg" },
                  { icon = " ", key = "c", desc = "Config", action = "<leader>fc" },
                  { icon = " ", key = "s", desc = "Restore Session", action = "<leader>qs" },
                  { icon = " ", key = "q", desc = "Quit", action = ":qa" },
                }
              '';
            };
          };
        };
      };
    };
}
