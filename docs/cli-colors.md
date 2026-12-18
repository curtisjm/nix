# Terminal application colors

After the first activation, start a fresh login shell to pick up the fzf options path. Use `fleet-theme select everforest` to change the palette. Each machine follows its own selection.

| Program | When colors change |
| --- | --- |
| bat and fzf | The next invocation uses the selected palette. Existing pagers and pickers stay open. |
| btop | Press Ctrl+R or reopen btop. Home Manager owns the settings file. Make lasting changes in Nix. |
| Claude Code | The next launch uses the custom Fleet theme. Unspecified colors inherit the dark preset. |
| Codex | The next launch updates code and diff highlighting. The terminal and Codex still control other interface colors. |
| Grok Build | The next launch uses a built-in approximation for Tokyo Night, Gruvbox or Rose Pine. Other themes use terminal colors, which can differ from the remote machine’s selection over SSH. |

An explicit Grok theme in `GROK_THEME` or `LC_GROK_THEME` takes precedence. The switcher leaves running agent sessions open.
