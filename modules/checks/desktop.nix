{ self, lib, ... }:
let
  hosts = self.nixosConfigurations;
  cfg = hosts.thinkpad.config;
  home = cfg.home-manager.users.curtis;
  shell = home.programs.noctalia;
  greeter = cfg.services.displayManager.noctalia-greeter;
  headless =
    host:
    !host.config.programs.hyprland.enable
    && !host.config.services.greetd.enable
    && !host.config.home-manager.users.curtis.programs.noctalia.enable;
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.desktop =
        assert lib.all headless [
          hosts.home-server
          hosts.office-server
        ];
        assert cfg.services.greetd.enable && greeter.enable;
        assert greeter.passwordlessSyncUsers == [ "curtis" ];
        assert cfg.security.polkit.enablePkexecWrapper;
        assert cfg.services.fprintd.enable && !cfg.security.pam.services.login.fprintAuth;
        assert lib.any (
          m: m.where == "/var/lib/noctalia-greeter" && m.what == "/persist${m.where}"
        ) cfg.systemd.mounts;
        assert shell.systemd.enable && !cfg.programs.noctalia.systemd.enable;
        pkgs.runCommand "desktop"
          {
            nativeBuildInputs = [
              shell.package
              cfg.programs.hyprland.package
              pkgs.python3
              pkgs.lua5_4
            ];
            XKB_CONFIG_ROOT = "${pkgs.xkeyboard-config}/share/X11/xkb";
            configFiles = pkgs.linkFarm "desktop-config" (
              lib.mapAttrsToList (name: file: {
                inherit name;
                path = file.source;
              }) (lib.filterAttrs (name: _: builtins.match "(noctalia|hypr)/.*" name != null) home.xdg.configFile)
            );
            greeterConfig =
              cfg.systemd.tmpfiles.settings."10-noctalia-greeter"."/var/lib/noctalia-greeter/greeter.toml"."L+".argument;
            verifyTheme = ../features/desktop/noctalia/check-theme.py;
            catalog = home.xdg.dataFile."fleet/themes".source;
            account = home.home.homeDirectory;
          }
          ''
            source ${./desktop.sh}
            lua ${./desktop.lua} "$XDG_CONFIG_HOME"/hypr/bindings/*.lua
            touch "$out"
          '';
    };
}
