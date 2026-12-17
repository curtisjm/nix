{
  flake.modules.nixos.remote-server = {
    users.users.curtis.linger = true;
    fileSystems."/" = {
      device = "tmpfs";
      fsType = "tmpfs";
      options = [
        "mode=755"
        "size=4G"
      ];
    };
  };
}
