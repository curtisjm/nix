# Change the theme

Run `fleet-theme list` to see the themes installed on this machine. Switch to Everforest and check the result with these commands.

```sh
fleet-theme select everforest
fleet-theme status
```

The selection survives login and system upgrades. Each machine remembers its own choice. Switching to a different theme selects its first wallpaper. Use `fleet-theme cycle` to advance to the next image and `fleet-theme toggle` to turn transparency off or restore the theme’s opacity and blur settings.

On the ThinkPad, Ayu Dark, Catppuccin Mocha and One Dark put the bar at the top. Gruvbox Dark puts it at the bottom. The other themes keep it on the right. Workspace switches are instant in every theme.

Neovim applies the native colorscheme to running editors. T3 Code Desktop on the ThinkPad adopts **Fleet** once. If you choose another theme, press **Ctrl+Alt+A** and select **Fleet** to follow the system again. On the Mac, select **Fleet** manually. The desktop follows the local machine’s palette even when you work on a remote project.

## Recover from a failed reload

Exit code 3 means the selection succeeded and at least one application failed to reload. Resolve the error printed for that application and run `fleet-theme restore`. This retries all integrations without changing your selection.

If a rollback removes the selected theme, activation selects the catalog default and keeps your transparency preference.

## Add a theme

Start with [Everforest](../themes/everforest/default.nix). Record the palette source and license alongside the local colors. Register the family in the [catalog](../themes/default.nix) and build the `theme-catalog` check for your platform. Activate the new generation once to install the additional choice.

## Use the colors in reading apps

On the ThinkPad, reopen Zathura to pick up the selected colors. Pages keep their original colors until you toggle recoloring with Ctrl+R.

On either laptop, open **Settings → Appearance → CSS snippets** in Obsidian and open the snippets folder for the vault. In that folder, run the following once. The command leaves any existing `fleet.css` in place.

```sh
ln -s "${XDG_STATE_HOME:-$HOME/.local/state}/fleet/current/obsidian.css" fleet.css
```

Choose the dark base scheme, reload snippets and enable **fleet**. After switching themes, reload snippets and toggle **fleet** off and on if the colors have not changed. Keep this link local to the machine. Its absolute path may differ across devices. To opt out, disable the snippet and remove only the link you created.

The [Obsidian snippet](https://obsidian.md/help/snippets) changes the background, text, links and selection. Vault settings and existing themes stay under your control.
