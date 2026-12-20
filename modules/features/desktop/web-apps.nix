{ inputs, ... }:
{
  flake.modules.homeManager.desktop-applications =
    { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      initialPreferences = pkgs.writeText "helium-initial-preferences.json" (
        builtins.toJSON {
          default_search_provider_data.template_url_data = {
            short_name = "Google";
            keyword = "google.com";
            url = "https://www.google.com/search?q={searchTerms}";
            prepopulate_id = 1;
          };
          session.restore_on_startup = 5; # New Tab page
          extensions.theme.system_theme = 1; # GTK
          helium.browser = {
            layout = 2; # Vertical tabs
            vertical_right_aligned = false;
            rounded_frame = false;
            zen_mode = true; # Frameless mode
          };
        }
      );

      helium = inputs.browser-helium.packages.${system}.default.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          ln -s ${initialPreferences} "$out/opt/helium/initial_preferences"
        '';
      });

      # Helium replaces this marker with its extension proxy after services consent.
      extension = id: {
        name = "net.imput.helium/External Extensions/${id}.json";
        value.text = builtins.toJSON {
          external_update_url = "https://update-url-to-be-replaced.qjz9zk";
        };
      };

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
        helium
        inputs.browser-zen.packages.${system}.beta
      ];

      xdg.configFile = builtins.listToAttrs [
        (extension "ghmbeldphafepmbegfdlkpapadhbakde") # Proton Pass
        (extension "aeblfdkhhhdcdjpifhhbdiojplfjncoa") # 1Password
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
