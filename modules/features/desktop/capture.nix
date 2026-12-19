{
  flake.modules.homeManager.noctalia =
    { config, pkgs, ... }:
    let
      ocr = pkgs.writeShellApplication {
        name = "capture-text";
        runtimeInputs = [
          (pkgs.tesseract.override { enableLanguages = [ "eng" ]; })
          pkgs.wl-clipboard
        ];
        text = ''
          text=$(tesseract stdin stdout)
          if [[ -n $text ]]; then
            printf '%s' "$text" | wl-copy
          fi
        '';
      };
      capture = pkgs.writeShellApplication {
        name = "desktop-capture";
        runtimeInputs = [
          config.programs.noctalia.package
          pkgs.coreutils
          pkgs.gpu-screen-recorder
          pkgs.libnotify
          pkgs.systemd
        ];
        text = ''
          export OCR_COMMAND=${ocr}/bin/capture-text
        ''
        + builtins.readFile ./capture.sh;
      };
    in
    {
      home.packages = [ capture ];
      programs.noctalia.settings.shell.screenshot = {
        directory = "${config.home.homeDirectory}/Pictures/Screenshots";
        copy_to_clipboard = true;
        save_to_file = true;
        annotate = true;
        freeze_screen = true;
        skip_annotate_on_copy_save = false;
      };
    };
}
