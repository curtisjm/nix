{ lib, ... }:
{
  flake.modules.homeManager.developmentTools =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.writeShellApplication {
          name = "preview";
          text = ''
            if [[ $# != 1 || ! $1 =~ ^[1-9][0-9]{0,4}$ ]] || (( $1 > 65535 )); then
              echo "Usage: preview PORT (1-65535)" >&2
              exit 2
            fi
            exec sudo ${lib.getExe pkgs.tailscale} serve --https="$1" "http://127.0.0.1:$1"
          '';
        })
      ];
    };
}
