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
  outline = mix 40 fg;
  errorText = import ../theme/_lib/mix.nix lib error 40 fg;
  success = roles.success or (builtins.elemAt roles.ansi 10);
  warning = builtins.elemAt roles.ansi 3;
  update = builtins.elemAt roles.ansi 2;
in
{
  name = "Fleet";
  appearance = "dark";
  canvas = bg;
  inherit accent;
  css = ''
    :root.dark {
      --radius: ${toString appearance.rounding}px;
      --radius-xl: var(--radius);
      --radius-2xl: var(--radius);
      --radius-3xl: var(--radius);
      --success: ${success};
      --success-foreground: ${success};
      --info: ${accent};
      --info-foreground: ${accent};
      --guest-foreground: ${roles.secondary};
    }
    :root:not([data-diff-color-scheme="blue-orange"]) {
      --diff-addition-foreground: var(--success-foreground);
      --diff-deletion-foreground: var(--error-foreground);
    }
    /* Linked PRs also appear in a tooltip outside the thread row. */
    [data-thread-item], [data-slot="tooltip-popup"] {
      --color-indigo-300: ${accent};
      --color-emerald-300: var(--success-foreground);
      --color-violet-300: ${roles.secondary};
      --color-red-300: var(--error-foreground);
      --color-zinc-400: ${mutedText};
      --color-teal-300: ${accent};
    }

    /* T3 paints the fill and frame on different layers when a banner or context row is present. */
    [data-slot="composer-shell"]::before,
    [data-slot="composer-host"],
    [data-slot="composer-host"]::before,
    [data-chat-composer-main-surface],
    [data-chat-composer-surface],
    [data-composer-banner-surface="detached"]::before {
      border-radius: var(--radius);
    }
    [data-composer-banner-surface="attached"]::before {
      border-radius: var(--radius) var(--radius) 0 0;
    }
    [data-slot="composer-banner-attachment"] + [data-slot="composer-banner-attachment"]
      [data-composer-banner-surface="attached"]::before {
      border-radius: 0;
    }
    [data-slot="composer-shell"] {
      --chat-composer-outline: ${outline};
      --chat-composer-highlight: transparent;
    }
    [data-slot="composer-host"]:focus-within {
      --chat-composer-contrast-outline: ${accent};
    }

    :is([data-slot="input-control"], [data-slot="textarea-control"], [data-slot="input-group"],
        [data-slot="number-field-group"], [data-slot="select-trigger"]).border-input {
      --control-radius: var(--radius);
      border-radius: var(--radius);
      &:not([aria-invalid="true"], :has([aria-invalid="true"])) {
        border-color: ${outline};
        box-shadow: none;
        &:focus-within { border-color: ${accent}; }
      }
    }
    ${
      if appearance.rounding == 0 then
        ''
          *, *::before, *::after { border-radius: 0 !important; }
        ''
      else
        ''
          :is(button, [role="button"], [data-slot="menu-popup"], [data-slot="popover-popup"],
              [data-slot="dialog-popup"], [data-user-message-bubble], [data-thread-item]) {
            border-radius: var(--radius);
          }
          :is(button, [role="button"])::before,
          :is(button, [role="button"])::after {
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
    errorForeground = errorText;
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
