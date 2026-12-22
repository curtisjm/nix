{ inputs, self, ... }:
{
  flake.modules.nixos.workstation = {
    nixpkgs.config.allowUnfreePackages = [
      "cursor"
      "obsidian"
      "slack"
      "spotify"
    ];

    programs.thunar.enable = true;
    home-manager.users.curtis.imports = [ self.modules.homeManager.desktop-applications ];
  };

  flake.modules.homeManager.desktop-applications =
    { pkgs, ... }:
    {
      programs.t3code.userSettings.defaultTheme = "fleet";

      home.packages = with pkgs; [
        code-cursor
        zed-editor
        inputs.llm-agents.packages.${stdenv.hostPlatform.system}.t3code-desktop
        inputs.llm-agents.packages.${stdenv.hostPlatform.system}.grok-bot
        cloudflared

        slack
        vesktop
        obsidian
        zathura

        spotify
        mpv
        proton-vpn
        proton-pass

        fastfetch
        yt-dlp
      ];
    };
}
