let
  aws = { pkgs, ... }: {
    home.packages = [
      pkgs.awscli2
      pkgs.ssm-session-manager-plugin
    ];
  };
in
{
  flake.modules = {
    nixos.office-server.home-manager.users.curtis = aws;
    darwin.development.home-manager.users.curtis =
      { pkgs, ... }:
      {
        imports = [ aws ];
        home.packages = [
          (pkgs.callPackage ../../../packages/vercel.nix { })
          (pkgs.callPackage ../../../packages/playwright-cli.nix { })
        ];
      };
  };
}
