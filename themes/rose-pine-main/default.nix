let
  p = import ./palette.nix;
  roles = with p; {
    bg = base;
    fg = text;
    accent = iris;
    secondary = foam;
    tertiary = rose;
    error = love;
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
  appearance = { };
}
