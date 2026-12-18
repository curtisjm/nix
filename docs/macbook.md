# Prepare the MacBook

The MacBook uses nix-darwin for system preferences, Home Manager for the development environment and Homebrew for native applications. The [application list](../modules/features/macos/applications.nix) uses Homebrew’s [current name for Cursor](https://formulae.brew.sh/cask/grok-build-app), `grok-build-app`. Grok Build’s command-line client comes from Nix.

## Before the first switch

**Activation uses Homebrew’s `zap` cleanup. It can remove unlisted applications and their data.** Back up any settings you want to keep. Review the proposed removals on the MacBook before activating a generation.

1. Check who manages the Nix daemon. This configuration sets `nix.enable = false` so the existing installer retains ownership. Run `nix store info --json` as Curtis and confirm that `trusted` is false. Confirm that Nix and Homebrew under `/opt/homebrew` both work.
2. From the fleet checkout, run the preview below. It writes a temporary Brewfile and declines cleanup. [Homebrew](https://docs.brew.sh/Manpage#bundle-cleanup) can return status 1 when it lists removals. Investigate any other errors before proceeding.

```sh
brewfile=$(mktemp)
nix eval --raw .#darwinConfigurations.mbp.config.homebrew.brewfile > "$brewfile" &&
  HOMEBREW_NO_AUTO_UPDATE=1 /opt/homebrew/bin/brew bundle cleanup --file="$brewfile" --zap </dev/null
rm -f "$brewfile"
```

3. Compare the list against installed casks and formulae. Check the Cursor rename, application data and any tools moving to Nix. Build the MacBook configuration with `just build` and confirm each replacement is present. Correct the application list and repeat the preview if needed.
4. Review existing cleanup schedules as described in [the fleet guide](../AGENTS.md#preview-weekly-cleanup). Run `just switch` only when ready to apply the changes.

## Check the first login

- Check that the macOS application firewall is on. After SSH enrollment, test tailnet access and confirm that direct LAN access fails.
- Confirm the default browser in System Settings. macOS may require launching Helium first.
- Check Accessibility permissions for yabai and skhd. Test Option with H, J, K and L to move focus. Hold Shift as well to move the window.
- Check the [Space bindings](../modules/features/macos/windows.nix) with Option to focus and Shift + Option to move a window. The configuration keeps native Spaces and disables automatic rearrangement. The existing global Space shortcuts take precedence over some Option accents and terminal Meta shortcuts.
- Check the existing yabai scripting addition requirements before using Space actions. The module permits the pinned yabai binary to reload its scripting addition when the Dock restarts. This configuration does not change System Integrity Protection.
- Check Caps Lock as Escape, Command + Space for Raycast and Touch ID for sudo. Keep the account password available.
