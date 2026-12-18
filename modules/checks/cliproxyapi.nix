{ self, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      hosts = self.nixosConfigurations // self.darwinConfigurations;
      native = lib.filterAttrs (_: h: h.pkgs.stdenv.hostPlatform.system == system) hosts;
      fixture = pkgs.writeShellScript "fixture" ''
        test "$#" = 2 && test "$1" = -config && test "$2" = "$PWD/config.yaml" || exit 1
        echo "$2"
      '';
      check =
        name: host:
        let
          hm = host.config.home-manager.users.curtis;
          claude = hm.programs.claude-code;
          linux = pkgs.stdenv.hostPlatform.isLinux;
          unit = hm.systemd.user.services.cliproxyapi;
          agent = hm.launchd.agents.cliproxyapi;
          proxy = lib.getExe host.pkgs.cliproxyapi;
          launcher = lib.init (lib.splitString " " claude.settings.apiKeyHelper) ++ [
            "127.0.0.1"
            "8317"
          ];
          start = launcher ++ [ proxy ];
        in
        assert !(hm.home.sessionVariables ? ANTHROPIC_BASE_URL);
        assert claude.configDir == "${hm.home.homeDirectory}/.claude";
        assert lib.elem claude.package hm.programs.t3code.package.providerPackages;
        assert
          if linux then
            unit.Service.ExecStart == [ (lib.escapeShellArgs start) ]
            && unit.Service.Restart == "on-failure"
            && lib.elem "default.target" unit.Install.WantedBy
            &&
              (host.config.users.users.curtis.linger == true) == lib.elem name [
                "office-server"
                "home-server"
              ]
          else
            agent.config.ProgramArguments == start
            && agent.enable
            && agent.domain == "gui"
            && agent.config.RunAtLoad
            && !agent.config.KeepAlive.SuccessfulExit;
        {
          settings = hm.home.file."${claude.configDir}/settings.json".source;
          command = launcher ++ [ fixture ];
          service = lib.optionals linux start;
        };
    in
    {
      checks.cliproxyapi =
        pkgs.runCommand "cliproxyapi-launcher"
          {
            cases = pkgs.writeText "cliproxyapi-cases.json" (builtins.toJSON (lib.mapAttrs check native));
          }
          ''
            ${lib.getExe pkgs.python3} -I ${./cliproxyapi.py} "$cases"
            touch "$out"
          '';
    };
}
