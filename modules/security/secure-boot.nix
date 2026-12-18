{ inputs, ... }:
{
  flake.modules.nixos.secure-boot =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      bundle = "/var/lib/sbctl";
      inherit (config.boot.lanzaboote) privateKeyFile publicKeyFile;
    in
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      boot.loader.systemd-boot.enable = lib.mkForce false;
      boot.lanzaboote = {
        enable = true;
        pkiBundle = bundle;
        allowUnsigned = false;
        autoGenerateKeys.enable = false;
        autoEnrollKeys.enable = false;
      };
      environment.systemPackages = [ pkgs.sbctl ];
      environment.persistence."/persist".directories = [
        {
          directory = bundle;
          user = "root";
          group = "root";
          mode = "0700";
        }
      ];

      # Initial installs can skip pre-switch checks. Guard the signing hook itself.
      system.build.installBootLoader = lib.mkForce (
        pkgs.writeShellScript "install-signed-bootloader" ''
          set -eu
          export PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.util-linux
            ]
          }:$PATH
          if ! mountpoint -q /persist || ! mountpoint -q ${config.boot.loader.efi.efiSysMountPoint} ||
             ! mountpoint -q ${bundle} || ! test ${bundle} -ef /persist${bundle} ||
             ! test "$(stat -c %u:%g:%a ${bundle})" = 0:0:700; then
            echo "Mount the ESP and root-only persistent sbctl bundle before signing." >&2
            exit 1
          fi
          for file in ${privateKeyFile} ${publicKeyFile}; do
            if ! test -f "$file" || ! test -s "$file" || ! test "$(realpath -e "$file")" = "$file" ||
               ! test "$(stat -c %u "$file")" = 0; then
              echo "Missing or invalid Secure Boot signing file: $file" >&2
              exit 1
            fi
          done
          case "$(stat -c %a ${privateKeyFile})" in
            400|600) ;;
            *) echo "The Secure Boot private key must be root-only." >&2; exit 1 ;;
          esac
          exec ${config.boot.loader.external.installHook} "$@"
        ''
      );
    };
}
