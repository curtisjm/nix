let
  p = import ./palette.nix;
  roles = with p; {
    bg = base;
    fg = text;
    accent = mauve;
    secondary = blue;
    tertiary = pink;
    error = red;
    border = overlay0;
    raised = surface0;
    selection = surface1;
    ansi = [
      surface1
      red
      green
      yellow
      blue
      pink
      teal
      subtext0
      surface2
      bright_red
      bright_green
      bright_yellow
      bright_blue
      bright_magenta
      bright_cyan
      subtext1
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "catppuccin-mocha";
    palette = p;
  };
  wallpapers = {
    primary = ./czerwinski.jpg;
    secondary = ./shapes.png;
  };
  appearance = {
    rounding = 16;
    gaps = 8;
    bar.position = "top";
    bar.margin = 8;
    bar.thickness = 38;
    blur = {
      size = 7;
      passes = 3;
    };
    surfaces = {
      active.opacity = 0.97;
      dock.opacity = 0.88;
    };
  };
}
