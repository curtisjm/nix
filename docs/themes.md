# Change the theme

Run `fleet-theme list` to see the themes installed on this machine. Switch to Everforest and check the result with these commands.

```sh
fleet-theme select everforest
fleet-theme status
```

The selection survives login and system upgrades. Each machine remembers its own choice. Switching to a different theme selects its first wallpaper. Use `fleet-theme cycle` to advance to the next image and `fleet-theme toggle` to turn transparency off or restore the theme’s opacity and blur settings.

Neovim applies the native colorscheme to running editors. In T3 Code Desktop, select **Fleet** once. The integration publishes a regular JSON file under that name because the theme loader skips symlinks.

## Recover from a failed reload

Exit code 3 means the selection succeeded and at least one application failed to reload. Resolve the error printed for that application and run `fleet-theme restore`. This retries all integrations without changing your selection.

If a rollback removes the selected theme, activation selects the catalog default and keeps your transparency preference.

## Add a theme

Start with [Everforest](../themes/everforest/default.nix). Record the palette source and license alongside the local colors. Register the family in the [catalog](../themes/default.nix) and build the `theme-catalog` check for your platform. Activate the new generation once to install the additional choice.
