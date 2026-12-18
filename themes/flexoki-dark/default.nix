let
  p = import ./palette.nix;
  roles = with p; {
    bg = black;
    fg = base200;
    accent = cyan-400;
    secondary = orange-400;
    tertiary = purple-400;
    error = red-400;
    border = base700;
    raised = base950;
    selection = base850;
    ansi = [
      base950
      red-600
      green-600
      yellow-600
      blue-600
      magenta-600
      cyan-600
      base200
      base500
      red-400
      green-400
      yellow-400
      blue-400
      magenta-400
      cyan-400
      paper
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "flexoki-dark";
    normal = { inherit (roles) bg fg; };
  };
  appearance = { };
}
