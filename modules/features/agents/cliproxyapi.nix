{
  flake.modules.homeManager.agents =
    { pkgs, lib, ... }:
    let
      host = "127.0.0.1";
      port = "8317";
      proxy = pkgs.cliproxyapi;
      command = [
        (lib.getExe pkgs.python3)
        "-I"
        "${./cliproxyapi.py}"
      ];
      start = command ++ [
        host
        port
        (lib.getExe proxy)
      ];
    in
    {
      home.packages = [ proxy ];
      programs.claude-code.settings = {
        env.ANTHROPIC_BASE_URL = "http://${host}:${port}";
        apiKeyHelper = lib.escapeShellArgs (command ++ [ "key" ]);
      };

      systemd.user.services.cliproxyapi = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        Unit.Description = "Local CLIProxyAPI for Claude Code";
        Service = {
          ExecStart = lib.escapeShellArgs start;
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };

      launchd.agents.cliproxyapi = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        enable = true;
        config = {
          ProgramArguments = start;
          RunAtLoad = true;
          KeepAlive.SuccessfulExit = false;
          ThrottleInterval = 5;
        };
      };
    };
}
