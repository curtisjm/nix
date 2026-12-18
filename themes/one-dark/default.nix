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
  appearance = { };
}
