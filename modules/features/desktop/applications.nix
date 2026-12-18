{ inputs, self, ... }:
{
  flake.modules.nixos.workstation = {
    nixpkgs.config.allowUnfreePackages = [
      "cursor"
      "obsidian"
      "slack"
      "spotify"
      "zoom"
    ];

    programs.thunar.enable = true;
    home-manager.users.curtis.imports = [ self.modules.homeManager.desktop-applications ];
  };

  flake.modules.homeManager.desktop-applications =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        code-cursor
        zed-editor
        inputs.llm-agents.packages.${stdenv.hostPlatform.system}.t3code-desktop

        slack
        zoom-us
        vesktop
        obsidian
        zathura

        spotify
        mpv
        proton-vpn
        proton-pass

        btop
        fastfetch
        yt-dlp
      ];
    };
}
