{
  flake.modules.darwin.workstation = {
    homebrew = {
      enable = true;
      onActivation.cleanup = "zap";
      casks = [
        "helium-browser"
        "zen"

        "ghostty"
        "grok-build-app" # Homebrew renamed the Cursor editor cask.
        "zed"
        "insomnia"

        "claude"
        "chatgpt"
        "t3-code" # Desktop only. Home Manager installs Numtide's CLI output.

        "obsidian"
        "notion"
        "notion-calendar"
        "linear"
        "granola"

        "slack"
        "discord"
        "zoom"

        "raycast"
        "karabiner-elements"
        "linearmouse"
        "proton-pass"
        "protonvpn"
        "spotify"
        "paper-design"
      ];
    };

    home-manager.users.curtis =
      { lib, pkgs, ... }:
      {
        # Launch Services may require confirmation or a first launch of Helium.
        home.activation.helium = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if ! run ${lib.getExe pkgs.defaultbrowser} helium; then
            echo "Open Helium and choose it as the default web browser in System Settings." >&2
          fi
        '';
      };
  };
}
