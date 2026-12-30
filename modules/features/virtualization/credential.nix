{
  flake.modules.nixos.libvirt-credential =
    { config, ... }:
    let
      key = "/var/lib/systemd/credential.secret";
      persistentKey = "/persist" + key;
    in
    {
      systemd.services.libvirt-host-key = {
        unitConfig = {
          RequiresMountsFor = [
            "/persist"
            "/var/lib/libvirt"
          ];
          AssertPathIsMountPoint = "/persist";
        };
        environment.SYSTEMD_CREDENTIAL_SECRET = persistentKey;
        serviceConfig.Type = "oneshot";
        script = ''
          if ! test -s ${persistentKey}; then
            if test -e /var/lib/libvirt/secrets/secrets-encryption-key; then
              echo "Restore the original systemd credential key before starting libvirt." >&2
              exit 1
            fi
            ${config.systemd.package}/bin/systemd-creds setup
          fi
        '';
      };
      systemd.mounts = [
        {
          what = persistentKey;
          where = key;
          type = "none";
          options = "bind";
          unitConfig.DefaultDependencies = false;
          requires = [ "libvirt-host-key.service" ];
          after = [ "libvirt-host-key.service" ];
          before = [ "umount.target" ];
          conflicts = [ "umount.target" ];
        }
      ];
    };
}
