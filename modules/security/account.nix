{ self, ... }:
{
  flake.modules.nixos.account = {
    imports = [ self.modules.nixos.secrets ];
    users.users.curtis = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
    };
  };
}
