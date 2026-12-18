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
      systemd.services.libvirtd.unitConfig = dependencies;
      systemd.services.libvirtd-config = {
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

      networking.firewall.interfaces.virbr0 = {
        allowedTCPPorts = [ 53 ];
        allowedUDPPorts = [
          53
          67
        ];
      };
    };
}
