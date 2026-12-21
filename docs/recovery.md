# Restore a machine and verify first login

A system generation restores the software and managed settings. User files, authentication and service data have separate lifecycles. Keep a known working revision and a tested, encrypted backup outside the machine. This repository does not schedule data backups.

## Before replacing a disk

1. Record the machine name, revision, disk layout and backup date offline. Verify that you can reach the recovery console and read the backup without the machine.
2. Save unpushed commits, worktrees, notes, local application data and other irreplaceable files from the home directory. Include the local state of agent sessions you need to resume. Treat the backup as sensitive.
3. Inventory named Docker volumes and bind mounts. Take application-consistent database dumps and record the matching application versions. Stop writers before taking filesystem copies. Test a restore in a disposable environment and check representative records. Keep the original data until the new system passes verification.
4. Check the [SOPS recovery path](secrets.md) separately. Verify that you can access the recovery vault independently of the fleet. Keep the ThinkPad disk passphrase and signing backup accessible offline. Never put private material in this checkout or attach it to a pull request.

## Restore in order

1. Recreate the host from the reviewed revision. For a replacement, enroll fresh machine identities and update recipients before installation. Keep two machines from sharing SSH host keys or Tailscale state. On the [MacBook](macbook.md), preview Homebrew removals before activation.
2. Restore selected files with their original ownership and permissions. Keep newly activated Home Manager links intact. Inspect collisions before copying dotfiles. Reauthenticate accounts where sessions expired. Confirm access to the expected repositories and notes.
3. Recreate service volumes, restore data with the matching application tools and verify it before accepting new writes. Check mounts against the [storage layout](storage.md). Restore only the state each service needs. Leave old machine identities, temporary directories and the Nix store out of the copy.
4. Check [tailnet access](ssh.md) and [local agent authentication](agent-integrations.md). Keep console access until remote login and interactive sudo work after two reboots. Test a small change and [roll it back](operations.md) on one machine. Confirm the other three stay on their previous generations.

## Verify each development environment

- Start a new shell outside the fleet checkout. Open a project in Neovim, navigate to a definition, format a disposable buffer and copy text back from an SSH session. Confirm project tooling takes precedence inside an approved development shell.
- Start each managed client. Load an installed skill that reads a template and calls a helper. Check that a fresh session uses the installed revision after changing Git branches. Keep the separate skills checkout out of the test.
- Compare signed-in tools with the [machine and client matrix](agent-integrations.md). Check again after a restart and inside T3 Code. Verify one shared integration, one allowed group and one exclusion where applicable. Confirm account-only connectors stay absent locally and local registrations stay absent from the web account. Do not record tokens or private tool output.
- Switch themes with unsaved editor text and a T3 conversation open. Check syntax and diff colors, prompt colors and conversation continuity. Reboot and confirm the selection survives.

## Check each server before relying on remote access

After reboot, check `loginctl show-user curtis -p Linger` and compare service start times with the first interactive login. A running service alone cannot establish that it started before login.

```sh
systemctl --user show t3code roborev cliproxyapi -p Id -p ActiveState -p ActiveEnterTimestamp
```

From a laptop, open a remote T3 project, run a project check and start a disposable Compose service. Confirm the published port is accessible locally and unreachable from a second machine. Disconnect and reconnect to a running tmux session. Check the office AWS profile with an authorized read-only operation. A normal expiration of a temporary session can still require sign-in.

## Check the laptops

On the ThinkPad, test cold boot and independent passphrase recovery. Check `bootctl status`. If Secure Boot is enabled, test signed rollback. Otherwise record enrollment and rollback as pending. Test lock and unlock with a fingerprint and password. Undocked, close the lid on battery and on external power. Confirm the session locks before suspend and requires authentication on resume. While docked, close the lid and confirm the external displays stay active. Check overnight battery drain before considering hibernation.

Confirm the Noctalia bar appears on the right of the ThinkPad display and at the top of each external monitor. In that session, try filtered launcher search with Ctrl+N and Ctrl+P, recall a clipboard item and confirm one notification per event. Confirm `hyprctl binds` lists “Increase width” and “Lock screen”. Then resize with Super+Ctrl+L and lock with Super+Ctrl+Shift+L. Check workspace numbering on both displays, undock, recover every window and reconnect. Check Helium and Zen separately. Reopen the Linear and Notion windows and verify session retention.

On the MacBook, use the [first-login checks](macbook.md#check-the-first-login) and verify Ghostty rendering and clipboard behavior. Confirm you can reconnect over the tailnet after sleep.

### Set up Helium on the ThinkPad

1. Open `helium://settings/privacy/services`. Review the service choices. Enable **Allow connecting to Helium services** and **Proxy extension downloads and updates**. Keep it on for updates.
2. After you save your work, quit Helium, including the Linear and Notion windows. Reopen Helium.
3. Check `helium://extensions` for Proton Pass, 1Password and the bundled uBlock Origin.

Helium reads the packaged defaults only on first run. To match them in an existing profile, open **Settings**.

- Under **Appearance and behavior**, select **Vertical**. Leave **Show vertical tabs on right side** off. Enable **Frameless mode** and select **Use GTK** for [system colors](toolkit.md).
- Under **Search engine**, select **Google**.
- Under **On startup**, select **Open the New Tab page**.
- In `helium://settings/system/shortcuts`, add Ctrl+[ to **Back** and Ctrl+] to **Forward**. Keep Alt+Left and Alt+Right.

The ThinkPad launcher gives Helium the GTK Emacs key theme. In the address bar, Ctrl+N and Ctrl+P move down and up through suggestions. Ctrl+A and Ctrl+E move to the start and end of the line. Use Ctrl+L to select the whole address.
