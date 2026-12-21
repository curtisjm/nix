let
  p = import ./palette.nix;
  roles = with p; {
    bg = base;
    fg = text;
    accent = iris;
    secondary = foam;
    tertiary = rose;
    error = love;
    success = leaf;
    border = muted;
    raised = surface;
    selection = selection;
    ansi = [
      overlay
      love
      pine
      gold
      foam
      iris
      rose
      text
      subtle
      love
      pine
      gold
      foam
      iris
      rose
      text
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "rose-pine-main";
    palette = p;
  };
  wallpapers = {
    primary = ./rain.png;
    secondary = ./dusk.jpg;
  };
  appearance = {
    rounding = 14;
    gaps = 7;
    borderSize = 1;
    bar.margin = 8;
    bar.thickness = 38;
    blur = {
      size = 8;
      passes = 3;
    };
    surfaces = {
      active.opacity = 0.96;
      inactive.opacity = 0.91;
      ghostty.opacity = 0.88;
      bar.opacity = 0.84;
      dock.opacity = 0.84;
    };
  };
}
