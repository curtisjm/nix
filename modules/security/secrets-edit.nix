let
  install =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      python = pkgs.python3.withPackages (ps: [ ps.pyyaml ]);
      runtime = pkgs.writeText "secrets-runtime.json" (
        builtins.toJSON {
          host = config.networking.hostName;
          inherit (config.sops.age) keyFile;
          user = "curtis";
          rules = ../../.sops.yaml;
          scanner = ../../scripts/scan-credentials.py;
          sudo = if pkgs.stdenv.hostPlatform.isDarwin then "/usr/bin/sudo" else "/run/wrappers/bin/sudo";
          env = lib.getExe' pkgs.coreutils "env";
          editor = lib.getExe' pkgs.neovim-unwrapped "nvim";
          plugin = "YUBIKEY";
          path = lib.makeBinPath [
            pkgs.age
            pkgs.sops
            pkgs.age-plugin-yubikey
          ];
          tmp = if pkgs.stdenv.hostPlatform.isLinux then "/dev/shm" else "/tmp";
        }
      );
    in
    {
      home-manager.users.curtis.home.packages = [
        (pkgs.writeShellScriptBin "secrets" ''
          exec ${lib.getExe python} -I ${./secrets-edit.py} ${runtime} "$@"
        '')
      ];
    };
in
{
  flake.modules.nixos.development = install;
  flake.modules.darwin.development = install;
}
