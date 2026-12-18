{ self, lib, ... }:
let
  hosts = self.nixosConfigurations;
  cfg = hosts.thinkpad.config;
  libvirt = cfg.virtualisation.libvirtd;
  persisted =
    service: directory:
    let
      unit = cfg.systemd.units."${service}.service".text;
    in
    lib.any (m: m.where == directory && m.what == "/persist${directory}") cfg.systemd.mounts
    &&
      lib.all
        (
          path:
          lib.hasInfix "RequiresMountsFor=${path}\n" unit
          && lib.hasInfix "AssertPathIsMountPoint=${path}\n" unit
        )
        [
          "/persist"
          directory
        ];
  headless =
    host:
    let
      c = host.config;
    in
    !c.hardware.bluetooth.enable
    && !c.services.fprintd.enable
    && !c.services.keyd.enable
    && !c.services.pipewire.enable
    && !c.services.tuned.enable
    && !c.virtualisation.libvirtd.enable
    && !c.programs.virt-manager.enable;
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.laptop =
        assert lib.all headless [
          hosts.home-server
          hosts.office-server
        ];
        assert persisted "bluetooth" "/var/lib/bluetooth";
        assert persisted "fprintd" "/var/lib/fprint";
        assert persisted "libvirtd-config" "/var/lib/libvirt";
        assert persisted "libvirtd" "/var/lib/libvirt";
        assert !lib.hasInfix "pam_fprintd.so" cfg.security.pam.services.login.text;
        assert lib.hasInfix "pam_unix.so" cfg.security.pam.services.login.text;
        assert !lib.hasInfix "pam_fprintd.so" cfg.security.pam.services.sudo.text;
        assert builtins.elem "libvirtd" cfg.users.users.curtis.extraGroups;
        assert builtins.elem "kvm-intel" cfg.boot.kernelModules;
        assert cfg.programs.virt-manager.enable && !libvirt.qemu.runAsRoot;
        pkgs.runCommand "laptop" { } ''
          ${lib.getExe cfg.services.keyd.package} check ${cfg.environment.etc."keyd/default.conf".source}

          export HOME="$TMPDIR"
          mkdir -p qemu/networks
          cp ${libvirt.package}/var/lib/libvirt/qemu/networks/default.xml qemu/networks/
          for run in 1 2; do
            (
              ${cfg.systemd.services.libvirtd-config.postStart}
            )
          done
          test qemu/networks/default.xml -ef qemu/networks/autostart/default.xml
          ${libvirt.package}/bin/virsh -c test:///default '
            net-destroy default;
            net-undefine default;
            net-define qemu/networks/autostart/default.xml;
            net-start default;
            net-dumpxml default
          ' > network
          grep -F "<forward mode='nat'" network
          grep -F "<bridge name='virbr0'" network
          grep -F "<dhcp>" network
          touch "$out"
        '';
    };
}
