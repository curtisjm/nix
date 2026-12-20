lib:
{ roles, appearance, ... }:
let
  inherit (roles)
    bg
    fg
    raised
    selection
    accent
    border
    error
    ;
  mix = import ../theme/_lib/mix.nix lib bg;
  mutedText = mix 75 fg;
  warning = builtins.elemAt roles.ansi 3;
  update = builtins.elemAt roles.ansi 2;
in
{
  name = "Fleet";
  appearance = "dark";
  canvas = bg;
  inherit accent;
  css = ''
    :root {
      --radius: ${toString appearance.rounding}px;
      --radius-xl: var(--radius);
      --radius-2xl: var(--radius);
      --radius-3xl: var(--radius);
    }
    ${
      if appearance.rounding == 0 then
        ''
          *, *::before, *::after { border-radius: 0 !important; }
        ''
      else
        ''
          :is(button, [role="button"], [data-slot="input"], [data-slot="select-trigger"],
              [data-slot="composer-host"], [data-user-message-bubble], [data-thread-item]) {
            border-radius: var(--radius);
          }
          :is(button, [role="button"], [data-slot="composer-host"])::before,
          :is(button, [role="button"], [data-slot="composer-host"])::after {
            border-radius: inherit;
          }
        ''
    }
    ::selection { background: ${selection}; color: ${fg}; }
  '';
  colors = {
    inherit
      accent
      border
      error
      warning
      update
      ;
    canvas = bg;
    chrome = bg;
    toolbar = bg;
    toolbarForeground = fg;
    toolbarBorder = raised;
    toolbarControl = raised;
    toolbarControlForeground = fg;
    toolbarControlHover = selection;
    surface = bg;
    surfaceRaised = raised;
    surfaceOverlay = raised;
    text = fg;
    textMuted = mutedText;
    input = border;
    focus = accent;
    accentForeground = bg;
    secondary = raised;
    secondaryForeground = fg;
    muted = raised;
    mutedForeground = mutedText;
    placeholder = mutedText;
    secondaryLabel = mutedText;
    iconMuted = mutedText;
    errorForeground = error;
    errorSurface = mix 15 error;
    warningForeground = warning;
    warningSurface = mix 15 warning;
    updateForeground = update;
    updateSurface = mix 15 update;
    accentSurface = selection;
    accentSurfaceForeground = fg;
    messageSurface = raised;
    messageForeground = fg;
    messageAction = accent;
    messageActionForeground = bg;
    messageActionHover = roles.tertiary;
    codeBackground = bg;
    codeForeground = fg;
    searchMatchBackground = selection;
    searchMatchForeground = fg;
    searchMatchActiveBackground = warning;
    searchMatchActiveForeground = bg;
    sidebar = bg;
    sidebarForeground = fg;
    sidebarMutedForeground = mutedText;
    sidebarControlSurface = raised;
    sidebarRowHover = raised;
    sidebarRowActive = selection;
    sidebarRowSelected = selection;
    sidebarBorder = raised;
    terminalBackground = bg;
    terminalForeground = fg;
    terminalCursor = fg;
    terminalSelection = selection;
    terminalScrollbar = border;
    terminalScrollbarHover = mutedText;
  };
}
