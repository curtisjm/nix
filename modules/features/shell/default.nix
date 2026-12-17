{
  flake.modules.nixos.shell = { pkgs, ... }: {
    programs.zsh.enable = true;
    users.users.curtis.shell = pkgs.zsh;
  };

  flake.modules.homeManager.shell.programs = {
    zsh = {
      enable = true;
      defaultKeymap = "viins";
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      shellAliases = {
        ll = "eza --long --git";
        lt = "eza --tree --level=2";
      };
    };
    starship.enable = true;
    atuin = {
      enable = true;
      flags = [ "--disable-up-arrow" ];
      settings = {
        auto_sync = false;
        update_check = false;
      };
    };
    zoxide.enable = true;
    fzf = {
      enable = true;
      enableZshIntegration = false;
    };
    bat.enable = true;
    eza = {
      enable = true;
      enableZshIntegration = false;
    };
  };
}
