# ThinkPad application colors

The selector changes the GTK theme while applications stay open. Leave Noctalia’s optional GTK and Qt template writers disabled so they cannot replace Home Manager’s stylesheets.

| Application toolkit | What to expect |
| --- | --- |
| GTK 3 | Open windows can update their backgrounds and accents immediately. |
| Qt 6 Widgets | Windows using the GTK 3 platform integration follow the new palette. Applications with custom styles may differ. |
| libadwaita | Reopen the application for the new colors. |
| Plain GTK 4 and Qt 5 | The test windows kept their native colors. |
| Icons and cursors | All themes use Adwaita with a 24 px cursor. Sign in again after initial setup. |

In Helium, select GTK appearance to let the browser use system colors. [Tabs and the address bar](https://github.com/imputnet/helium-linux/issues/131) can differ from the rest of the desktop. Zen’s automatic appearance can follow the system dark preference. Switching between dark themes can leave [Zen’s toolbar and sidebar](https://github.com/zen-browser/desktop/issues/6074) unchanged. The selector leaves browser profiles alone.
