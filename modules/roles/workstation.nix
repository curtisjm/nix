{
  flake.modules.nixos.workstation = {
    networking.networkmanager.enable = true;
    environment.persistence."/persist".directories = [
      {
        directory = "/etc/NetworkManager/system-connections";
        mode = "0700";
      }
      "/var/lib/NetworkManager"
    ];
  };
  flake.modules.darwin.workstation.system.defaults.dock.mru-spaces = false;
}
