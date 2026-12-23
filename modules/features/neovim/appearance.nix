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
      extraConfigLuaPre = builtins.readFile ./appearance.lua;
    };

  flake.modules.homeManager.neovim =
    { config, pkgs, ... }:
    let
      useTerminal = pkgs.stdenv.hostPlatform.isLinux && config.programs.ghostty.enable;
    in
    {
      fleet.theme.apps.neovim = {
        events = [ "select" ] ++ pkgs.lib.optional useTerminal "toggle";
        render = theme: {
          "neovim.json" = builtins.toJSON (
            theme.editor
            // {
              inherit (theme.roles) ansi;
              inherit (theme.appearance) mode;
              transparent = useTerminal && theme.surfaces.ghostty.opacity < 1;
            }
          );
        };
        reload = ''
          failed=0
          for server in "''${1%/*}"/editors/*; do
            [ -L "$server" ] || continue
            if [ ! -S "$server" ] || ! kill -0 "''${server##*/}" 2>/dev/null; then
              ${pkgs.coreutils}/bin/rm -f "$server"
              continue
            fi
            ${pkgs.neovim-unwrapped}/bin/nvim --headless --server "$(${pkgs.coreutils}/bin/readlink "$server")" \
              --remote-expr "execute('luafile ${./appearance.lua}')" || failed=1
          done
          exit "$failed"
        '';
      };
    };
}
