let
  p = import ./palette.nix;
  roles = with p; {
    bg = sumiInk3;
    fg = fujiWhite;
    accent = crystalBlue;
    secondary = oniViolet;
    tertiary = carpYellow;
    error = samuraiRed;
    border = sumiInk6;
    raised = sumiInk4;
    selection = waveBlue1;
    ansi = [
      sumiInk0
      autumnRed
      autumnGreen
      boatYellow2
      crystalBlue
      oniViolet
      waveAqua1
      oldWhite
      fujiGray
      samuraiRed
      springGreen
      carpYellow
      springBlue
      springViolet1
      waveAqua2
      fujiWhite
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "kanagawa-wave";
    palette = p;
  };
  wallpapers = {
    primary = ./wave.jpg;
    secondary = ./snow.png;
  };
  appearance = {
    rounding = 8;
    gaps = 7;
    borderSize = 1;
    bar.margin = 6;
    bar.thickness = 36;
    blur = {
      size = 6;
      passes = 2;
    };
    surfaces = {
      ghostty.opacity = 0.94;
      bar.opacity = 0.90;
      dock.opacity = 0.90;
    };
  };
}
