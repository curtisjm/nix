let
  palette = import ./palette.nix;
  p = builtins.mapAttrs (_: builtins.head) palette;
in
{
  inherit palette;
  editor = {
    colorscheme = "everforest";
    background = "medium";
    inherit palette;
  };
  wallpapers = {
    primary = ./forest.jpg;
    secondary = ./ferns.jpg;
  };
  appearance = {
    rounding = 5;
    gaps = 4;
    animations = false;
    surfaces = {
      ghostty.opacity = 0.96;
      bar = {
        opacity = 1.0;
        blur = false;
      };
      notification.opacity = 0.92;
      inactive.opacity = 0.91;
    };
  };
  roles = with p; {
    inherit fg;
    bg = bg0;
    accent = green;
    secondary = blue;
    tertiary = yellow;
    error = red;
    border = grey0;
    raised = bg2;
    selection = bg_visual;
    ansi =
      let
        normal = [
          bg3
          red
          green
          yellow
          blue
          purple
          aqua
          fg
        ];
      in
      normal ++ normal;
  };
}
