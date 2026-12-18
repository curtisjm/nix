{
  inputs,
  self,
  lib,
  ...
}:
let
  home = self.nixosConfigurations.thinkpad.config.home-manager.users.curtis;
  entry =
    id:
    let
      package = lib.findSingle (
        p: p.name == "${id}.desktop"
      ) (throw "Missing ${id} launcher") (throw "Duplicate ${id} launcher") home.home.packages;
    in
    "${package}/share/applications/${id}.desktop";
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.web-apps =
        assert lib.elem inputs.browser-helium.packages.${system}.default home.home.packages;
        pkgs.runCommand "web-apps"
          {
            nativeBuildInputs = [
              pkgs.glib
              (pkgs.writeShellScriptBin "helium" ''
                printf '%s\n' "$@" > "$HOME/arguments"
              '')
            ];
            helium = inputs.browser-helium.packages.${system}.default;
            mimeApps = home.xdg.configFile."mimeapps.list".source;
            linear = entry "linear";
            notion = entry "notion";
          }
          ''
            test -x "$helium/bin/helium"
            test -s "$helium/share/applications/helium.desktop"
            export HOME="$TMPDIR"
            mkfifo "$HOME/arguments"

            for type in text/html application/xhtml+xml x-scheme-handler/{http,https}; do
              grep -Fx "$type=helium.desktop" "$mimeApps"
            done

            checkLauncher() {
              local entry=$1 name=$2 url=$3
              grep -Fx "Name=$name" "$entry"
              if grep -E '^(Hidden|NoDisplay|Terminal)=true' "$entry"; then exit 1; fi
              ln -s "$(sed -n 's/^Icon=//p' "$entry")" "$name.png"
              test -s "$name.png"
              gio launch "$entry"
              timeout 5 cat "$HOME/arguments" > received
              printf '%s\n' "--app=$url" | diff -u - received
              cat received
            }

            checkLauncher "$linear" Linear https://linear.app/
            checkLauncher "$notion" Notion https://www.notion.so/
            if cmp -s Linear.png Notion.png; then
              echo "Both launchers use the same icon" >&2
              exit 1
            fi
            touch "$out"
          '';
    };
}
