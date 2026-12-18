let
  p = import ./palette.nix;
  roles = with p; {
    bg = nord0;
    fg = nord4;
    accent = nord8;
    secondary = nord9;
    tertiary = nord7;
    error = nord11;
    border = nord3;
    raised = nord1;
    selection = nord2;
    ansi = [
      nord1
      nord11
      nord14
      nord13
      nord9
      nord15
      nord8
      nord5
      nord3
      nord11
      nord14
      nord13
      nord9
      nord15
      nord7
      nord6
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "nord";
    normal = { inherit (roles) bg fg; };
  };
  appearance = { };
}
