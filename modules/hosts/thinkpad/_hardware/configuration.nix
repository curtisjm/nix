{ modulesPath, ... }:
let
  state = "/var/lib/fprint";
  mounts = [
    "/persist"
    state
  ];
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  nixpkgs.hostPlatform = "x86_64-linux";

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "nvme"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-intel" ];
  hardware.cpu.intel.npu.enable = true;

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "overload(control, esc)";
        "leftshift+leftmeta+f23" = "layer(meta)";
      };
    };
  };

  # Noctalia uses fprintd directly and login PAM for the password in parallel.
  services.fprintd = {
    enable = true;
    enablePam = false;
  };

  security.pam.services.sudo = {
    fprintAuth = true;
    rules.auth.fprintd.settings.timeout = 10;
  };

  environment.persistence."/persist".directories = [
    {
      directory = state;
      mode = "0700";
    }
  ];
  systemd.services.fprintd.unitConfig = {
    RequiresMountsFor = mounts;
    AssertPathIsMountPoint = mounts;
  };
}
