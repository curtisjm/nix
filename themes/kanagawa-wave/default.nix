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
  appearance = { };
}
