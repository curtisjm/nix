{ self, ... }:
let
  workstation.home-manager.users.curtis.imports = [ self.modules.homeManager.ghostty ];
in
{
  flake.modules = {
    nixos = { inherit workstation; };
    darwin = { inherit workstation; };
    homeManager.ghostty =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin;
      in
      {
        home.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
        programs.ghostty = {
          enable = true;
          package = if isDarwin then null else pkgs.ghostty;
          settings = {
            mouse-hide-while-typing = true;
            window-decoration = true;
            # Home Manager may validate the config before the first restore.
            config-file = "?${config.xdg.stateHome}/fleet/current/ghostty";
          }
          // lib.optionalAttrs isDarwin {
            macos-option-as-alt = true;
            macos-titlebar-style = "hidden";
          }
          // lib.optionalAttrs (!isDarwin) {
            confirm-close-surface = false;
            gtk-single-instance = true;
          };
        };
      };
  };
}
