{ self, lib, ... }:
let
  home = host: host.config.home-manager.users.curtis;
  inherit (self.nixosConfigurations) thinkpad office-server home-server;
  inherit (self.darwinConfigurations) mbp;
  laptop = home thinkpad;
  mac = home mbp;
  shell =
    h:
    h.programs.tmux.enable
    && h.programs.starship.enable
    && h.programs.starship.enableZshIntegration
    && h.fleet.theme.apps ? tmux
    && h.fleet.theme.apps ? starship;
  graphical = h: h.programs.ghostty.enable && h.fleet.theme.apps ? ghostty;
  headless = h: !h.programs.ghostty.enable && !(h.fleet.theme.apps ? ghostty);
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.terminal =
        assert lib.all (host: shell (home host)) [
          thinkpad
          mbp
          office-server
          home-server
        ];
        assert lib.all (host: headless (home host)) [
          office-server
          home-server
        ];
        assert graphical laptop && laptop.programs.ghostty.package != null;
        assert graphical mac && mac.programs.ghostty.package == null;
        assert lib.any (c: c.name == "ghostty") mbp.config.homebrew.casks;
        pkgs.runCommand "terminal"
          {
            nativeBuildInputs = with pkgs; [
              laptop.fleet.theme.package
              laptop.programs.ghostty.package
              self.packages.${system}.neovim
              laptop.programs.tmux.package
              laptop.programs.starship.package
              dbus
              sway-unwrapped
              swaybg
              grim
              wtype
              openssh
              jq
            ];
            FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ pkgs.nerd-fonts.jetbrains-mono ]; };
            LIBGL_DRIVERS_PATH = "${pkgs.mesa}/lib/dri";
            __EGL_VENDOR_LIBRARY_FILENAMES = "${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json";
            XKB_CONFIG_ROOT = "${pkgs.xkeyboard-config}/share/X11/xkb";
            sshCheck = ./terminal-ssh.sh;
            nss = "${pkgs.nss_wrapper}/lib/libnss_wrapper.so";
            catalog = import ../features/theme/_lib/catalog.nix {
              inherit pkgs;
              inherit (laptop.fleet.theme) themes default;
              apps = {
                inherit (laptop.fleet.theme.apps)
                  ghostty
                  tmux
                  starship
                  neovim
                  ;
              };
            };
            ghosttyConfig = laptop.xdg.configFile."ghostty/config".source;
            tmuxConfig = laptop.xdg.configFile."tmux/tmux.conf".source;
            starshipConfig = laptop.home.sessionVariables.STARSHIP_CONFIG;
            profileHome = laptop.home.homeDirectory;
          }
          ''
            export HOME=$TMPDIR/home XDG_RUNTIME_DIR=$TMPDIR/runtime SHELL=${pkgs.bash}/bin/bash
            mkdir -m700 "$HOME" "$XDG_RUNTIME_DIR"
            export TMUX_TMPDIR=$XDG_RUNTIME_DIR
            timeout 60 dbus-run-session --config-file=${pkgs.dbus}/share/dbus-1/session.conf -- bash ${./terminal.sh}
            touch "$out"
          '';
    };
}
