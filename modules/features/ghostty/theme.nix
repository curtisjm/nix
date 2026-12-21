{
  flake.modules.homeManager.ghostty =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      fleet.theme.apps.ghostty = {
        events = [
          "select"
          "toggle"
        ];
        render =
          {
            roles,
            surfaces,
            appearance,
            ...
          }:
          {
            ghostty = ''
              background = ${roles.bg}
              foreground = ${roles.fg}
              cursor-color = ${roles.fg}
              cursor-text = ${roles.bg}
              selection-background = ${roles.selection}
              selection-foreground = ${roles.fg}
              background-opacity = ${toString surfaces.ghostty.opacity}
              font-family = ${appearance.font}
              font-size = ${
                toString (if pkgs.stdenv.hostPlatform.isDarwin then appearance.size else config.gtk.font.size)
              }
              ${lib.concatStringsSep "\n" (lib.imap0 (i: c: "palette = ${toString i}=${c}") roles.ansi)}
            '';
          };
        reload =
          let
            # Linux limits the process name of .ghostty-wrapped to 15 bytes.
            findAllGhosttyProcesses =
              if pkgs.stdenv.hostPlatform.isDarwin then
                ''/usr/bin/pgrep -u "$UID" -fx '/Applications/Ghostty[.]app/Contents/MacOS/ghostty' ''
              else
                ''${pkgs.procps}/bin/pgrep -u "$UID" --signal USR2 --require-handler -x 'ghostty|[.]ghostty-wrappe' '';
          in
          ''
            if pids=$(${findAllGhosttyProcesses}); then
              kill -USR2 $pids
            else
              [ "$?" -eq 1 ] || exit 1
              echo "ghostty: next launch" >&2
            fi
          '';
      };
    };
}
