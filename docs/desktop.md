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

## Move between windows and displays

Hold Super and use H, J, K or L to focus left, down, up or right. Add Shift to move the window or Ctrl to resize it. Super+Alt+L cycles through dwindle, master and scrolling layouts on the current workspace.

Focus a window and press Super+P to pin it in the bottom-right corner across workspaces on that monitor. After pinning or switching workspaces, focus returns to the most recently used unpinned window there, if available. Leave fullscreen first. Super+left-drag moves it and Super+right-drag resizes it. Focus it and press Super+P again to unpin it on the current workspace. For video without browser controls, use the browser’s picture-in-picture button first.

Each monitor has ten numbered workspaces. Super+1 through Super+0 select a workspace on the focused monitor. Press Super+Shift+number to send the window and stay on the current workspace. Add Alt to follow the window. Super+Ctrl+Tab returns to the last workspace on that monitor.

| Action | Shortcut |
| --- | --- |
| Move a window to another monitor | Super+Shift+Ctrl+Arrow |
| Move a workspace to another monitor | Super+Shift+Alt+Arrow |
| Send a window to the scratchpad | Super+Alt+S |
| Show or hide the scratchpad | Super+S |
| Show or hide the dropdown terminal | Super+Grave |

For example, to put a browser on workspace 3 of a projector to your right, focus the projector and press Super+3. Focus the browser on the laptop and press Super+Shift+Ctrl+Right. The window goes to the active workspace on the projector.

## Dock the ThinkPad

The Dell S3425DW sits above the laptop, centered at 1.25× scale and 120 Hz. Move the pointer up from the laptop to reach it.

Connecting the first external display moves the laptop’s workspaces 1–10 to it. If you were on workspace 3, keyboard focus follows workspace 3 and its windows onto the external display. The laptop gets a separate set numbered 1–10. Closing and reopening the lid leaves the external desktop in place. Occupied workspaces from a disconnected screen remain accessible through Super+Tab and Super+Shift+Tab with a `+` label.

Unplugging the last external display returns the main set to the laptop. With the lid closed, the panel stays off during lock and suspend until you reopen it. Closing the lid without an external display requests suspend.

[Display events](../modules/features/desktop/hyprland/displays.lua) control the panel. [Workspace assignments](../modules/features/desktop/hyprland/workspaces.lua) use the monitor description saved in `$XDG_STATE_HOME/hypr-monitors` (default `~/.local/state/hypr-monitors`). Identical displays get separate sets, but their order can change when both reconnect without distinct serials. Check the active screens with `hyprctl monitors` and the lid switch name with `hyprctl devices`.

## Capture the screen

Press Print to annotate a region or Shift+Print to capture the screen. Noctalia saves screenshots in `~/Pictures/Screenshots` and copies them to the clipboard. Super+Print copies a color and Super+Ctrl+Print copies recognized text.

Super+Ctrl+C opens the capture menu. Press Alt+Print, choose the audio source and select whether to include a webcam overlay. The overlay uses `/dev/video0`. Choose the screen or window in the sharing dialog. Closing that dialog cancels the recording. Press Alt+Print again to stop. Recordings go to `~/Videos/Recordings`. If recording fails, check `journalctl --user -u desktop-recording.service`.
