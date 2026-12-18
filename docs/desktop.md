# Use the ThinkPad desktop

Choose Hyprland in the Noctalia greeter. Noctalia runs the bar, launcher, notifications, clipboard, lock screen and session menu. The greeter can copy appearance settings from Curtis’s session. Login still requires authentication.

| Action | Shortcut |
| --- | --- |
| Open Ghostty | Super+Enter |
| Search apps, windows and actions | Super+Space |
| Move down or up in search | Ctrl+N or Ctrl+P |
| Open Control Center | Super+Alt+Space |
| Search clipboard history | Super+X |
| Choose a theme or toggle transparency | Super+Ctrl+T |
| Cycle wallpapers | Super+Ctrl+W |
| Open the session menu | Super+Escape |
| Lock the screen | Super+Ctrl+Shift+L |

Noctalia locks after five minutes of inactivity, turns off the screen after ten and requests suspend after thirty. Verify locking before suspend, password fallback and fingerprint unlock at the laptop before relying on them.

## Change a setting

Edit [Hyprland](../modules/features/desktop/hyprland/) for monitor layout, keybindings, input and window behavior. Edit [Noctalia](../modules/features/desktop/noctalia/) for shell panels, search, the lock screen and notifications. Change [idle timeouts](../modules/features/desktop/idle.nix) to adjust when the session locks, turns off the display or suspends. [Theme selection](themes.md) controls shared colors and transparency.

If a saved Noctalia preference overrides the selected theme, check the effective configuration with `noctalia config export full --credentials omit`. Reset the conflicting preference in Noctalia and reapply the theme. Keep unrelated preferences intact.
