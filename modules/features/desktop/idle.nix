{
  flake.modules.homeManager.noctalia.programs.noctalia.settings.idle.behavior = {
    lock = {
      enabled = true;
      action = "lock";
      timeout = 300;
    };
    screen-off = {
      enabled = true;
      action = "screen_off";
      timeout = 600;
    };
    suspend = {
      enabled = true;
      action = "lock_and_suspend";
      timeout = 1800;
    };
  };
}
