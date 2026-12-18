{ self, ... }:
{
  flake.modules.nixos.workstation = {
    imports = [
      self.modules.nixos.desktop-devices
      self.modules.nixos.desktop-virtualization
    ];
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
