{ self, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      hm = self.nixosConfigurations.office-server.config.home-manager.users.curtis;
      enroll = lib.findSingle (p: p.name == "roborev-enroll") null null hm.home.packages;
    in
    {
      checks = lib.optionalAttrs (system == "x86_64-linux") {
        roborev =
          pkgs.runCommand "roborev-enrollment"
            {
              nativeBuildInputs = [
                self.packages.${system}.roborev
                enroll
                pkgs.git
                pkgs.jq
              ];
              serverConfig = hm.home.file.".roborev/config.toml".source;
            }
            ''
              bash ${./roborev.sh} "$serverConfig"
              touch "$out"
            '';
      };
    };
}
