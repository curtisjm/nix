let
  state = "/var/lib/bluetooth";
  mounts = [
    "/persist"
    state
  ];
in
{
  flake.modules.nixos.desktop-devices = {
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    hardware.bluetooth.enable = true;
    environment.persistence."/persist".directories = [
      {
        directory = state;
        mode = "0700";
      }
    ];
    systemd.services.bluetooth.unitConfig = {
      RequiresMountsFor = mounts;
      AssertPathIsMountPoint = mounts;
    };
  };
}
