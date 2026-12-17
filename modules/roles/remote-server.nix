{
  flake.modules.nixos.remote-server = {
    imports = [ ../features/storage/_lib/server-mounts.nix ];
    users.users.curtis.linger = true;
    nix.optimise = {
      automatic = true;
      dates = [ "Tue 03:00" ];
    };
    environment.persistence."/persist" = {
      files = [ "/etc/machine-id" ];
      directories = [ "/var/lib/nixos" ];
    };
  };
}
