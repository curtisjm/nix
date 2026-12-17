{
  flake.modules.homeManager.developmentTools =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        curl
        fd
        gh
        jq
        just
        ripgrep
        unzip
      ];
    };
}
