{ self, ... }:
{
  flake.modules.nixos.workstation = {
    imports = [
      self.modules.nixos.desktop-devices
      self.modules.nixos.desktop-virtualization
      self.modules.nixos.hyprland
      self.modules.nixos.noctalia
    ];
    home-manager.users.curtis.imports = [
      self.modules.homeManager.hyprland
      self.modules.homeManager.noctalia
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
