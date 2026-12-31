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
          "network-icon"
          "volume"
          "battery"
          "control-center"
        ];
      };
    };
    widget = {
      network-icon = {
        type = "network";
        show_label = false;
      };
      privacy.hide_inactive = true;
      workspaces = {
        label_source = "name";
        show_labels = true;
        max_label_chars = 3;
        monitors = [ ];
      };
    };
  };
}
