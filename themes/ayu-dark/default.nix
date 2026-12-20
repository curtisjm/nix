let
  p = import ./palette.nix;
  roles = with p; {
    bg = ui_bg;
    fg = editor_fg;
    accent = common_accent;
    secondary = syntax_entity;
    tertiary = syntax_constant;
    error = common_error;
    border = ui_fg;
    raised = ui_panel_bg;
    selection = editor_selection_active;
    ansi = [
      ui_bg
      syntax_markup
      vcs_added
      common_accent
      syntax_tag
      syntax_constant
      syntax_regexp
      editor_fg
      ui_fg
      vcs_removed
      syntax_string
      syntax_func
      syntax_entity
      syntax_constant
      syntax_regexp
      editor_fg
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "ayu-dark";
    normal = { inherit (roles) bg fg; };
  };
  wallpapers = {
    primary = ./canal.jpg;
    secondary = ./city.jpg;
  };
  appearance = {
    rounding = 3;
    gaps = 4;
    borderSize = 1;
    animations = false;
    bar.position = "top";
    bar.thickness = 30;
    blur = {
      size = 4;
      passes = 2;
    };
    surfaces = {
      active.opacity = 0.95;
      inactive.opacity = 0.91;
      ghostty.opacity = 0.94;
      bar.opacity = 0.92;
      dock.opacity = 0.92;
    };
  };
}
