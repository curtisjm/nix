let
  endWidgets = network: [
    "privacy"
    "tray"
    "notifications"
    network
    "volume"
    "battery"
    "control-center"
  ];
in
{
  flake.modules.homeManager.noctalia.programs.noctalia.settings = {
    bar = {
      order = [ "main" ];
      main = {
        position = "top";
        reserve_space = true;
        start = [
          "launcher"
          "workspaces"
        ];
        center = [ "clock" ];
        end = endWidgets "network";
        monitor.internal = {
          match = "eDP-1";
          position = "right";
          end = endWidgets "network-icon";
        };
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
