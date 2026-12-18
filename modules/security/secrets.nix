{ inputs, ... }:
let
  identity = keyFile: { config, ... }: {
    sops.age = {
      inherit keyFile;
      sshKeyPaths = [ ];
    };
    sops.gnupg.sshKeyPaths = [ ];
    assertions = [
      {
        assertion =
          config.sops.age.keyFile == keyFile
          && config.sops.age.sshKeyPaths == [ ]
          && config.sops.gnupg.sshKeyPaths == [ ];
        message = "Use only the dedicated persistent age identity for SOPS.";
      }
    ];
  };
in
{
  flake.modules.darwin.secrets.imports = [
    inputs.sops-nix.darwinModules.sops
    (identity "/var/db/sops-nix/key.txt")
  ];

  flake.modules.nixos.secrets =
    {
      config,
      lib,
      specialArgs,
      ...
    }:
    let
      path = ../../secrets/hosts + "/${config.networking.hostName}.yaml";
      hostFile = specialArgs.fleetHostFile or (if builtins.pathExists path then path else null);
      enrolled = hostFile != null;
      password = config.sops.secrets.curtis-password-hash.path;
    in
    {
      imports = [
        inputs.sops-nix.nixosModules.sops
        (identity "/persist/var/lib/sops-nix/key.txt")
      ];

      sops.secrets = lib.mkIf enrolled {
        curtis-password-hash = {
          sopsFile = hostFile;
          neededForUsers = true;
        };
      };
      users = lib.mkIf enrolled {
        mutableUsers = false;
        users.curtis.hashedPasswordFile = password;
      };

      system.preSwitchChecks.account =
        if !enrolled then
          ''
            echo "Enroll the encrypted password for curtis before switching to an ephemeral root." >&2
            exit 1
          ''
        else
          ''
            if ! test -s ${lib.escapeShellArg config.sops.age.keyFile}; then
              echo "Missing persistent SOPS identity. Refusing to switch." >&2
              exit 1
            fi
            if test -e ${lib.escapeShellArg password} && ! test -s ${lib.escapeShellArg password}; then
              echo "Empty password file for curtis. Refusing to switch." >&2
              exit 1
            fi
          '';
    };
}
