let
  p = import ./palette.nix;
in
{
  palette = p;
  editor = {
    colorscheme = "tokyonight-moon";
    palette = p // {
      git = p.git // {
        ignore = p.dark3;
      };
      terminal = with p; {
        inherit
          black
          red
          green
          yellow
          blue
          magenta
          cyan
          red_bright
          green_bright
          yellow_bright
          blue_bright
          magenta_bright
          cyan_bright
          ;
        black_bright = terminal_black;
        white = fg_dark;
        white_bright = fg;
      };
    };
  };
  wallpapers = {
    primary = ./sunset.png;
    secondary = ./moon.png;
  };
  appearance = {
    rounding = 0;
    gaps = 4;
    animations = false;
    blur = {
      size = 12;
      passes = 3;
    };
    surfaces = {
      active.opacity = 0.88;
      inactive.opacity = 0.80;
      bar.opacity = 0.86;
      dock.opacity = 0.86;
    };
  };
  roles = with p; {
    inherit bg fg;
    accent = blue;
    secondary = magenta;
    tertiary = cyan;
    error = red1;
    border = comment;
    raised = bg_highlight;
    selection = bg_visual;
    ansi = [
      black
      red
      green
      yellow
      blue
      magenta
      cyan
      fg_dark
      terminal_black
      red_bright
      green_bright
      yellow_bright
      blue_bright
      magenta_bright
      cyan_bright
      fg
    ];
  };
}
