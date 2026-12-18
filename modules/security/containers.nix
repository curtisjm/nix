let
  dataRoots = [
    {
      directory = "/var/lib/docker";
      mode = "0710";
    }
    {
      directory = "/var/lib/containerd";
      mode = "0700";
    }
  ];
in
{
  flake.modules.nixos.containers = {
    virtualisation.docker = {
      enable = true;
      daemon.settings = {
        ip = "127.0.0.1";
        default-network-opts.bridge."com.docker.network.bridge.host_binding_ipv4" = "127.0.0.1";
      };
    };

    users.users.curtis.extraGroups = [ "docker" ];

    environment.persistence."/persist".directories = dataRoots;
    systemd.services.docker.unitConfig = {
      RequiresMountsFor = [ "/persist" ] ++ map (root: root.directory) dataRoots;
      AssertPathIsMountPoint = "/persist";
    };
  };
}
