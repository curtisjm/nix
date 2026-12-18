{
  flake.modules.homeManager.ghostty =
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
        # Homebrew owns the app bundle on the Mac.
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
          gtk-single-instance = true;
        };
      };
    };
}
