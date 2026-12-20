let
  p = import ./palette.nix;
  roles = with p; {
    bg = bg0;
    inherit fg;
    accent = blue;
    secondary = purple;
    tertiary = cyan;
    error = red;
    border = grey;
    raised = bg1;
    selection = bg3;
    ansi = [
      black
      red
      green
      yellow
      blue
      purple
      cyan
      fg
      grey
      red
      green
      yellow
      blue
      purple
      cyan
      fg
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "onedark";
    palette = p;
  };
  wallpapers = {
    primary = ./dunes.jpeg;
    secondary = ./skyline.jpg;
  };
  appearance = {
    rounding = 6;
    gaps = 4;
    borderSize = 1;
    bar.position = "top";
    bar.thickness = 32;
    blur = {
      size = 4;
      passes = 2;
    };
    surfaces = {
      active.opacity = 0.99;
      inactive.opacity = 0.97;
      ghostty.opacity = 0.97;
      bar.opacity = 0.96;
      dock.opacity = 0.96;
    };
  };
}
