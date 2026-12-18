{
  flake.modules.darwin.workstation = {
    system.keyboard = {
      enableKeyMapping = true;
      remapCapsLockToEscape = true;
    };

    system.defaults = {
      dock = {
        autohide = true;
        persistent-apps = [ ];
        tilesize = 50;
        expose-group-apps = false;
        launchanim = false;
      };
      spaces.spans-displays = false;
      NSGlobalDomain = {
        AppleShowAllFiles = true;
        AppleICUForce24HourTime = true;
        AppleInterfaceStyle = "Dark";
        KeyRepeat = 2;
        InitialKeyRepeat = 12;
        ApplePressAndHoldEnabled = false;
        NSAutomaticWindowAnimationsEnabled = false;
      };
      loginwindow.GuestEnabled = false;
      finder.AppleShowAllExtensions = true;
      universalaccess.reduceMotion = true;
    };

    security.pam.services.sudo_local.touchIdAuth = true;

    home-manager.users.curtis =
      { lib, ... }:
      {
        home.activation.spotlightShortcut = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys \
            -dict-add 64 '<dict><key>enabled</key><false/></dict>'
        '';
      };
  };
}
