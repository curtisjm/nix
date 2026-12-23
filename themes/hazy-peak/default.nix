# Recreated from hooxoo's Noctalia gallery screenshot. The visible Umbriel
# config supplies the grays and rose. The mountain image is a generated recreation.
# https://noctalia.dev/_app/immutable/assets/hooxoo.BDx1wjn0.webp
let
  roles = {
    bg = "#cccccc";
    fg = "#474747";
    accent = "#333333";
    secondary = "#505050";
    tertiary = "#575757";
    error = "#873f3f";
    border = "#9a9a9a";
    raised = "#bcbcbc";
    selection = "#aeaeae";
    ansi = [
      "#333333"
      "#873f3f"
      "#40574b"
      "#585450"
      "#474d52"
      "#5d485a"
      "#385959"
      "#535353"
      "#555555"
      "#903838"
      "#355542"
      "#624d2c"
      "#35495f"
      "#594057"
      "#305454"
      "#4b4b4b"
    ];
  };
in
{
  inherit roles;
  editor = {
    colorscheme = "quiet";
    highlights = with roles; {
      Normal = { inherit bg fg; };
      Identifier = { inherit fg; };
      Constant = { inherit fg; };
      Statement = {
        fg = accent;
        bold = true;
      };
      MatchParen = {
        bg = selection;
        fg = accent;
        bold = true;
      };
      Search = {
        bg = selection;
        fg = accent;
      };
      CurSearch.link = "PmenuSel";
      IncSearch.link = "PmenuSel";
      Error.link = "DiagnosticError";
      Comment = {
        fg = "#4a4a4a";
        italic = true;
      };
      LineNr.fg = "#555555";
      CursorLine.bg = raised;
      CursorLineNr = {
        bg = raised;
        fg = accent;
      };
      Visual.bg = selection;
      StatusLine = {
        bg = fg;
        fg = bg;
      };
      Pmenu = {
        bg = raised;
        inherit fg;
      };
      PmenuSel = {
        bg = accent;
        fg = bg;
      };
      DiffAdd = {
        bg = "#b4c4b6";
        inherit fg;
      };
      DiffDelete = {
        bg = "#ccafaf";
        inherit fg;
      };
      DiagnosticError.fg = builtins.elemAt ansi 1;
    };
  };
  wallpapers.primary = ./peak.png;
  appearance = {
    mode = "light";
    rounding = 0;
    gaps = 3;
    borderSize = 3;
    bar = {
      margin = 0;
      thickness = 36;
      borderSize = 0;
      widgets = {
        capsule = true;
        center = [
          "launcher"
          "clock"
          "session"
        ];
        start = [ "workspaces" ];
      };
    };
    blur = {
      size = 5;
      passes = 2;
    };
    surfaces = {
      active.opacity = 0.98;
      inactive.opacity = 0.96;
      ghostty.opacity = 0.96;
      bar.opacity = 1.0;
      dock.opacity = 0.98;
      panel.mode = "solid";
    };
  };
}
