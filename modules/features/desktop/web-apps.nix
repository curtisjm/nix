{ inputs, ... }:
{
  flake.modules.homeManager.desktop-applications =
    { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      icon =
        name: hash:
        pkgs.fetchurl {
          url = "https://raw.githubusercontent.com/homarr-labs/dashboard-icons/a3b1928ca23eb004d33577c7473474aeb0d58bef/png/${name}.png";
          inherit hash;
        };

      webApp = name: url: image: {
        inherit name;
        exec = "helium --app=${url}";
        icon = "${image}";
        categories = [ "Office" ];
        terminal = false;
      };
    in
    {
      home.packages = [
        inputs.browser-helium.packages.${system}.default
        inputs.browser-zen.packages.${system}.beta
      ];

      xdg.mimeApps = {
        enable = true;
        defaultApplications = lib.genAttrs [
          "text/html"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
        ] (_: "helium.desktop");
      };

      xdg.desktopEntries = {
        linear = webApp "Linear" "https://linear.app/" (
          icon "linear-dark" "sha256-uxNrMAHSd8GqVsiSrZGzeQvDo/XGUQ4NBpEz9oDWYpQ="
        );
        notion = webApp "Notion" "https://www.notion.so/" (
          icon "notion" "sha256-OF02Dpltw2u1ln7j7rG9shtp/st0sHhMU1dBVqlz9vE="
        );
        zoom = webApp "Zoom" "https://app.zoom.us/" (
          icon "zoom" "sha256-rQT8FK8/7NzIp21/tcY8Ap7SbHlTYbPKWWL4GoarOt0="
        );
      };
    };
}
