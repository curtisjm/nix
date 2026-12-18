# Update an enrolled machine

Use this procedure only after installation and enrollment. Run the commands from the fleet checkout on a laptop. Start from a clean, reviewed revision so another laptop can reproduce the same deployment.

## Check the revision

Run `nix develop`, then `just check`. To check one host during an edit, run `just check-host office-server` with the relevant hostname. This prints a derivation path. It does not build the system or contact the machine.

The [update workflow](../.github/workflows/update.yml) runs on Sundays and accepts a space-separated list of input names on a manual run. It proposes lockfile changes for review. Check the workflow summary for skipped builds before merging. Homebrew upgrades run separately.

## Switch a laptop

1. Run `just build` on the laptop you intend to update. The recipe chooses the ThinkPad on x86 Linux and the MacBook on Apple silicon.
2. On the MacBook, [preview Homebrew cleanup](macbook.md) before switching. Review every removal and associated data directory.
3. Run `just switch` and authenticate when prompted. Check your shell and open a new editor session.

## Update a server

1. Confirm [SSH access](ssh.md) and console recovery. Keep your current SSH session open.
2. Run `just deploy office-server` or `just deploy home-server`. The recipe validates the target and schema before sending the build to the selected server. Authenticate at the interactive sudo prompt.
3. Check the command result. After deploy-rs finishes, the recipe reconnects and checks the T3 Code, Roborev and CLIProxyAPI user services.

A failed build leaves the running generation in place. A failed activation or missed confirmation triggers deploy-rs rollback. Reconnect and verify the current generation before retrying.

**A failed service check happens after deployment.** The new generation may still be active. On the server, inspect the affected service with `systemctl --user status <service>` and `journalctl --user -u <service> -b`. If the new revision caused the failure, redeploy the last known working revision from a clean checkout. Use console recovery if SSH is unavailable.
