{ self, lib, ... }:
let
  state = "/var/lib/libvirt";
  mounts = [
    "/persist"
    state
  ];
  dependencies = {
    RequiresMountsFor = mounts;
    AssertPathIsMountPoint = mounts;
  };
in
{
  flake.modules.nixos.desktop-virtualization =
    { pkgs, ... }:
    {
      imports = [ self.modules.nixos.libvirt-credential ];
      virtualisation.libvirtd = {
        enable = true;
        sshProxy = false;
        qemu = {
          package = pkgs.qemu_kvm;
          runAsRoot = false;
        };
      };
      users.users.curtis.extraGroups = [ "libvirtd" ];
      programs.virt-manager.enable = true;
      programs.dconf.enable = true;

      environment.persistence."/persist".directories = [ state ];
      systemd.services = {
        libvirtd.wantedBy = lib.mkForce [ ];
        libvirt-guests.wantedBy = lib.mkForce [ "libvirtd.service" ];
        virt-secret-init-encryption.unitConfig.RequiresMountsFor = "/var/lib/systemd/credential.secret";
        libvirtd.unitConfig = dependencies // {
          RequiresMountsFor = mounts ++ [ "/var/lib/systemd/credential.secret" ];
        };
        libvirtd-config = {
          unitConfig = dependencies;
          serviceConfig.WorkingDirectory = state;
          # NixOS copies the default NAT network here before libvirtd starts.
          postStart = ''
            cd qemu/networks
            test -s default.xml
            mkdir -p autostart
            ln -sfn ../default.xml autostart/default.xml
          '';
        };
      };
    };
}
