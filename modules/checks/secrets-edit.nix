{
  perSystem =
    { pkgs, lib, ... }:
    let
      python = pkgs.python3.withPackages (ps: [ ps.pyyaml ]);
    in
    {
      checks.secrets-edit =
        pkgs.runCommand "secrets-edit"
          {
            nativeBuildInputs = [
              pkgs.age
              pkgs.sops
              pkgs.neovim-unwrapped
            ];
          }
          ''
            ${lib.getExe python} -I ${./secrets-edit.py} \
              ${../security/secrets-edit.py} ${../../scripts/scan-credentials.py} \
              ${../../.sops.yaml} ${pkgs.age.src}/tag/internal/age-plugin-tagtest/plugin-tagtest.go
            touch "$out"
          '';
    };
}
