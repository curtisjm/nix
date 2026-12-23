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
  # Keep small chip labels legible on raised message surfaces.
  chipSecondary = import ../theme/_lib/mix.nix lib roles.secondary 35 fg;
  chipError = import ../theme/_lib/mix.nix lib error 60 fg;
  success = roles.success or (builtins.elemAt roles.ansi 10);
  warning = builtins.elemAt roles.ansi 3;
  update = builtins.elemAt roles.ansi 2;
  yellow = builtins.elemAt roles.ansi 11;
  aqua = builtins.elemAt roles.ansi 14;
  # T3 0.1.16 drops syntax.dark from environment themes. Pierre emits inline
  # hex colors in chat and Chromium serializes them as RGB in the composer.
  pierreColors = {
    "737373" = mix 80 fg; # comments
    "5ecc71" = success; # strings
    "61d5c0" = aqua;
    "64d1db" = aqua;
    "ffd452" = yellow;
    "68cdf2" = roles.secondary; # literals
    "ff678d" = roles.secondary; # keywords
    "08c0ef" = aqua;
    "9d6afb" = accent; # functions
    "d568ea" = yellow; # types
    "ffa359" = roles.tertiary;
    "ffab16" = roles.tertiary;
    "a3a3a3" = fg;
    "009fff" = accent;
    "ff855e" = roles.secondary;
    "60d199" = aqua;
    "636363" = fg; # punctuation
    "69b1ff" = accent;
    "fafafa" = fg;
    "07c480" = success;
    "ff2e3f" = errorText;
    "ffca00" = yellow;
    "adadb1" = mutedText; # file icons
    "ff6762" = errorText;
    "d5512f" = errorText;
  };
  pierreRule =
    hex: color:
    let
      rgb =
        lib.concatMapStringsSep ", "
          (offset: toString (lib.fromHexString (builtins.substring offset 2 hex)))
          [
            0
            2
            4
          ];
    in
    ''
      :is(.chat-markdown-codeblock pre span, svg[data-pierre-icon]):is([style^="color:#${hex}" i], [style^="color: rgb(${rgb})"]) {
        color: ${color} !important;
      }
    '';
in
{
  name = "Fleet";
  appearance = appearance.mode;
  canvas = bg;
  inherit accent;
  css = ''
    :root[data-theme-id] {
      --radius: ${toString appearance.rounding}px;
      --control-radius: var(--radius);
      --app-scrollbar-thumb: ${border};
      --app-scrollbar-thumb-hover: ${mutedText};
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
    /* Pierre renders rows inside a shadow root. Its host accepts these color and layout variables. */
    @media (forced-colors: none) {
      file-tree-container {
        --radius-md: var(--radius);
        --trees-border-radius-override: var(--radius);
        --trees-accent-override: ${accent};
        --trees-border-color-override: ${border};
        --trees-indent-guide-bg-override: ${border};
        --trees-input-bg-override: ${raised};
        --trees-hover-bg-override: ${raised};
        --trees-selected-bg-override: ${selection};
        --trees-selected-fg-override: ${fg};
        --trees-scrollbar-thumb-override: ${border};
        --trees-status-added-override: var(--diff-addition-foreground);
        --trees-status-untracked-override: var(--diff-addition-foreground);
        --trees-status-deleted-override: var(--diff-deletion-foreground);
        --trees-status-modified-override: ${yellow};
        --trees-status-renamed-override: ${accent};
        --trees-icon-gray: ${mutedText};
        --trees-icon-red: ${errorText};
        --trees-icon-vermilion: ${errorText};
        --trees-icon-orange: ${roles.tertiary};
        --trees-icon-yellow: ${yellow};
        --trees-icon-green: ${success};
        --trees-icon-teal: ${aqua};
        --trees-icon-cyan: ${aqua};
        --trees-icon-blue: ${accent};
        --trees-icon-indigo: ${accent};
        --trees-icon-purple: ${roles.secondary};
        --trees-icon-pink: ${roles.secondary};
        --trees-icon-mauve: ${chipSecondary};
        --document-icon-stroke: ${accent};
      }
    }

    @media (forced-colors: none) {
      ${lib.concatStrings (lib.mapAttrsToList pierreRule pierreColors)}
    }
    .chat-markdown-codeblock pre {
      color: ${fg} !important;
    }
    .chat-markdown-codeblock,
    .chat-markdown :not(pre) > code {
      border-radius: var(--radius);
    }
    .chat-markdown :not(pre) > code {
      background: ${raised};
      color: ${fg};
    }
    .chat-markdown.user-message-markdown :not(pre) > code {
      background: ${bg};
    }
    html[data-theme-id] :is(.chat-markdown, .composer-tiptap) .chat-markdown-codeblock-header {
      background: ${raised};
      color: ${fg};
      padding-bottom: 0.375rem;
      border-bottom: 1px solid ${border};
    }

    /* T3 sets chip colors inline on html. Override them where the chips inherit them. */
    body {
      --context-chip-file: ${accent};
      --context-chip-mention: ${accent};
      --context-chip-image: ${accent};
      --context-chip-video: ${roles.tertiary};
      --context-chip-terminal: ${success};
      --context-chip-element: ${roles.tertiary};
      --context-chip-preview-annotation: ${roles.tertiary};
      --context-chip-review-comment: ${chipSecondary};
      --context-chip-pull-request: ${accent};
      --context-chip-pr-open: ${success};
      --context-chip-pr-draft: ${fg};
      --context-chip-pr-merged: ${chipSecondary};
      --context-chip-pr-closed: ${chipError};
      --context-chip-skill: ${chipSecondary};
      --context-chip-model: ${roles.tertiary};
      --context-chip-thread: ${accent};
      --context-chip-environment: ${success};
      --context-chip-citation: ${accent};
      --context-chip-doc-pdf: ${chipError};
      --context-chip-doc-word: ${accent};
      --context-chip-doc-spreadsheet: ${success};
      --context-chip-doc-slides: ${roles.tertiary};
      --context-chip-doc-epub: ${chipSecondary};
    }
    [data-thread-item], [data-thread-details-card], [data-slot="badge"], [data-slot="tooltip-popup"] {
      --color-indigo-600: ${accent};
      --color-emerald-600: var(--success-foreground);
      --color-violet-600: ${roles.secondary};
      --color-red-600: var(--error-foreground);
      --color-zinc-500: ${mutedText};
      --color-teal-600: ${accent};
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
              [data-slot="dialog-popup"], [data-slot="tooltip-popup"], [data-user-message-bubble], [data-thread-item],
              [data-thread-details-card]) {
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
