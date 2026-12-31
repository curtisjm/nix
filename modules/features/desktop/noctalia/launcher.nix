{
  flake.modules.homeManager.noctalia.programs.noctalia.settings = {
    shell.launcher = {
      layout = "simple";
      categories = false;
      app_grid = false;
      providers = {
        windows.global = true;
        panels.global = true;
        session.global = true;
      };
    };
    keybinds = {
      validate = [
        "return"
        "kp_enter"
      ];
      cancel = [ "escape" ];
      down = [
        "down"
        "ctrl+n"
      ];
      up = [
        "up"
        "ctrl+p"
      ];
    };
  };
}
