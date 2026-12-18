lib: roles:
let
  inherit (roles)
    bg
    fg
    raised
    selection
    accent
    secondary
    tertiary
    border
    error
    ;
  green = builtins.elemAt roles.ansi 2;
  yellow = builtins.elemAt roles.ansi 3;
  gradient = name: start: mid: end: {
    "${name}_start" = start;
    "${name}_mid" = mid;
    "${name}_end" = end;
  };
  colors = {
    main_bg = bg;
    main_fg = fg;
    title = fg;
    hi_fg = accent;
    selected_bg = selection;
    selected_fg = fg;
    followed_bg = raised;
    followed_fg = tertiary;
    inactive_fg = border;
    graph_text = fg;
    meter_bg = raised;
    div_line = border;
    proc_misc = secondary;
    cpu_box = accent;
    mem_box = secondary;
    net_box = tertiary;
    proc_box = green;
    proc_pause_bg = error;
    proc_follow_bg = tertiary;
    proc_banner_bg = accent;
    proc_banner_fg = bg;
  }
  // gradient "cpu" green yellow error
  // gradient "temp" green yellow error
  // gradient "used" green yellow error
  // gradient "process" green yellow error
  // gradient "free" error yellow green
  // gradient "available" error yellow green
  // gradient "cached" accent tertiary green
  // gradient "download" green tertiary accent
  // gradient "upload" accent secondary yellow;
in
lib.concatStrings (
  lib.mapAttrsToList (key: color: ''
    theme[${key}]="${color}"
  '') colors
)
