{
  perSystem = { pkgs, ... }: {
    devShells.default = pkgs.mkShellNoCC {
      packages = with pkgs; [
        age
        deadnix
        gitleaks
        jq
        just
        nixfmt
        (python3.withPackages (ps: [ ps.pyyaml ]))
        sops
        statix
      ];
    };
  };
}
