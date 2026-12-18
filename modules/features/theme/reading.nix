let
  notes.fleet.theme.apps.obsidian = {
    render = { roles, ... }: {
      "obsidian.css" = ''
        body.theme-dark {
          --background-primary: ${roles.bg};
          --background-secondary: ${roles.raised};
          --background-modifier-border: ${roles.border};
          --text-normal: ${roles.fg};
          --text-selection: ${roles.selection};
          --text-accent: ${roles.accent};
          --link-color: ${roles.accent};
          --link-external-color: ${roles.secondary};
          --interactive-accent: ${roles.accent};
          --text-on-accent: ${roles.bg};
          --text-error: ${roles.error};
        }
      '';
    };
    reload = ":";
  };
  reader = { config, ... }: {
    xdg.configFile."zathura/zathurarc".source =
      config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/fleet/current/zathurarc";
    fleet.theme.apps.zathura = {
      render = { roles, ... }: {
        zathurarc = ''
          set default-bg "${roles.bg}"
          set default-fg "${roles.fg}"
          set statusbar-bg "${roles.raised}"
          set statusbar-fg "${roles.fg}"
          set inputbar-bg "${roles.raised}"
          set inputbar-fg "${roles.fg}"
          set completion-bg "${roles.bg}"
          set completion-fg "${roles.fg}"
          set completion-highlight-bg "${roles.selection}"
          set completion-highlight-fg "${roles.fg}"
          set notification-error-bg "${roles.error}"
          set notification-error-fg "${roles.bg}"
          set recolor-darkcolor "${roles.fg}"
          set recolor-lightcolor "${roles.bg}"
        '';
      };
      reload = ''echo "Zathura: next launch"'';
    };
  };
in
{
  flake.modules = {
    nixos.workstation.home-manager.users.curtis.imports = [
      notes
      reader
    ];
    darwin.workstation.home-manager.users.curtis.imports = [ notes ];
  };
}
