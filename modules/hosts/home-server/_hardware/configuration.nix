{ modulesPath, ... }:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  nixpkgs.hostPlatform = "x86_64-linux";
  nixpkgs.config.allowUnfreePackages = [ "nvidia-x11" ];
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    cpu.amd.updateMicrocode = true;
    nvidia.open = true;
    nvidia.nvidiaSettings = false;
    nvidia-container-toolkit.enable = true;
  };
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "usb_storage"
    "sd_mod"
  ];
}
