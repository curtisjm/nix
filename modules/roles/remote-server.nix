{
  flake.modules.nixos.remote-server = {
    imports = [ ../features/storage/_lib/server-mounts.nix ];
    users.users.curtis.linger = true;
    environment.persistence."/persist" = {
      files = [ "/etc/machine-id" ];
      directories = [ "/var/lib/nixos" ];
    };
  };
}
