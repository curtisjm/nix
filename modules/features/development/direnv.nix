{
  flake.modules.homeManager.developmentTools.programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;

    # Fail a broken project shell before direnv exec can use cached or fleet tools.
    stdlib = "nix_direnv_disallow_fallback";
    config.global.strict_env = true;
  };
}
