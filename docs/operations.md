# Update an enrolled machine

Use this procedure only after installation and enrollment. Keep the fleet checkout at `~/nix` on each machine. On a new machine with GitHub SSH access, run `git clone git@github.com:curtisjm/nix.git ~/nix`. Run the recipes from that checkout. Start from a clean, reviewed revision so another laptop can reproduce the same deployment.

## Check the revision

In `nix develop`, run `just check-host office-server` with the relevant hostname to evaluate one system. This prints a derivation path without building the system or contacting the machine. See [local checks](../AGENTS.md#choose-local-checks) for other options.

To update dependencies manually, run `just update` for all inputs or `nix flake update nixpkgs` for a single input. Review `git diff -- flake.lock` before committing. Homebrew upgrades run separately.

## Rebuild this machine

1. Run `cd ~/nix` and `git pull --ff-only` to pick up merged changes.
2. Run `just build`. Linux uses the short hostname to select `thinkpad`, `home-server` or `office-server`. Apple silicon uses `mbp`.
3. On the MacBook, [preview Homebrew cleanup](macbook.md) and review every removal.
4. Run `just switch` as your normal user. Authenticate when prompted for sudo.
5. On a server, run `systemctl --user is-active t3code roborev cliproxyapi` and check for three `active` lines. A local switch skips the remote service checks.

After activation, open a new login shell. Home Manager sets `NH_FLAKE` to `$HOME/nix`, so you can run `nh os switch` on Linux or `nh darwin switch --hostname mbp` on the Mac from any directory. The Just recipes always use the checkout you run them from.

A local switch has no automatic rollback if you lose SSH. For changes to networking, SSH or authentication, use the remote procedure from a laptop.

## Deploy to a server from a laptop

1. Confirm [SSH access](ssh.md) and console recovery. Keep your current SSH session open.
2. Run `just deploy office-server` or `just deploy home-server`. The recipe validates the target and schema before sending the build to the selected server. Authenticate at the interactive sudo prompt.
3. Check the command result. After deploy-rs finishes, the recipe reconnects and checks the T3 Code, Roborev and CLIProxyAPI user services.

A failed build leaves the running generation in place. A failed activation or missed confirmation triggers deploy-rs rollback. Reconnect and verify the current generation before retrying.

**A failed service check happens after deployment.** The new generation may still be active. On the server, inspect the affected service with `systemctl --user status <service>` and `journalctl --user -u <service> -b`. If the new revision caused the failure, redeploy the last known working revision from a clean checkout. Use console recovery if SSH is unavailable.
