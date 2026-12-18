{
  flake.modules.homeManager.noctalia.programs.noctalia.settings = {
    bar = {
      order = [ "main" ];
      main = {
        position = "right";
        reserve_space = true;
        start = [
          "launcher"
          "workspaces"
        ];
        center = [ "clock" ];
        end = [
          "privacy"
          "tray"
          "notifications"
          "network"
          "volume"
          "battery"
          "control-center"
        ];
      };
    };
    widget.privacy.hide_inactive = true;
    widget.workspaces = {
      label_source = "name";
      show_labels = true;
      max_label_chars = 3;
      monitors = [ ];
    };
  };
}
