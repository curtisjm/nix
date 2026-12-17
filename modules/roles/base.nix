{ inputs, self, ... }:
let
  home = {
    useGlobalPkgs = true;
    useUserPackages = true;
  };
in
{
  flake.modules.nixos.base =
    { config, lib, ... }:
    let
      password = config.users.users.curtis.hashedPasswordFile;
    in
    {
      system = {
        stateVersion = "26.11";
        preSwitchChecks.account =
          if password == null then
            ''
              echo "Enroll the encrypted password for curtis before switching to an ephemeral root." >&2
              exit 1
            ''
          else
            ''
              if ! test -s /persist/var/lib/sops-nix/key.txt; then
                echo "Missing persistent SOPS identity. Refusing to switch." >&2
                exit 1
              fi
              if test -e ${lib.escapeShellArg password} && ! test -s ${lib.escapeShellArg password}; then
                echo "Empty password file for curtis. Refusing to switch." >&2
                exit 1
              fi
            '';
      };
      imports = [
        inputs.home-manager.nixosModules.home-manager
        self.modules.nixos.maintenance
        inputs.impermanence.nixosModules.impermanence
        self.modules.nixos.impermanence
        self.modules.nixos.temporary-storage
        self.modules.nixos.storage-monitoring
      ];
      boot.loader.systemd-boot.enable = true;
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      time.timeZone = "America/Los_Angeles";
      users.users.curtis = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
      };
      home-manager = home // {
        users.curtis.home.stateVersion = "26.11";
      };
    };

  flake.modules.darwin.base = {
    imports = [
      inputs.home-manager.darwinModules.home-manager
      self.modules.darwin.maintenance
    ];
    nix.enable = false;
    users.users.curtis.home = "/Users/curtis";
    system.primaryUser = "curtis";
    system.stateVersion = 6;
    home-manager = home // {
      users.curtis.home.stateVersion = "25.05";
    };
  };
}
