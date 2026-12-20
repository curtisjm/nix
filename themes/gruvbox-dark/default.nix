let
  p = import ./palette.nix;
  roles = with p; {
    bg = dark0;
    fg = light1;
    accent = bright_blue;
    secondary = bright_purple;
    tertiary = bright_orange;
    error = bright_red;
    border = dark4;
    raised = dark1;
    selection = dark2;
    ansi = [
      dark0
      neutral_red
      neutral_green
      neutral_yellow
      neutral_blue
      neutral_purple
      neutral_aqua
      light4
      gray
      bright_red
      bright_green
      bright_yellow
      bright_blue
      bright_purple
      bright_aqua
      light1
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "gruvbox";
    palette_overrides = p;
  };
  wallpapers = {
    primary = ./streets.jpg;
    secondary = ./valley.png;
  };
  appearance = {
    rounding = 4;
    gaps = 5;
    borderSize = 3;
    animations = false;
    bar.position = "bottom";
    bar.thickness = 36;
    blur = {
      size = 3;
      passes = 2;
    };
    surfaces = {
      active.opacity = 0.99;
      inactive.opacity = 0.96;
      ghostty.opacity = 0.96;
      bar.opacity = 0.97;
      dock.opacity = 0.97;
    };
  };
}
