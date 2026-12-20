# Check a fleet change

Keep private keys, credentials, and local account data outside this public repository. Do not activate or deploy a system to verify a change.

## Prepare the checkout

1. Start `nix develop` in a clean checkout before you edit files. Nix can copy tracked files to the store during evaluation.
2. Run `git config --get core.hooksPath`. If Git prints a path, keep the existing hook configuration and run the staged scan manually.
3. If Git uses the default hooks directory and no pre-commit hook exists, run `ln -s "$PWD/scripts/pre-commit" "$(git rev-parse --git-path hooks)/pre-commit"`.

## Verify changes

1. Open the affected host under `modules/hosts`. Follow its imports into `modules/roles`.
2. Stage new files by name. Run `python3 scripts/scan-credentials.py staged` before you commit.
3. Run `just check` in the development shell. It scans the working tree and evaluates all hosts without activation.
4. Run `just check-host thinkpad` for a single system derivation. Substitute another host name as needed.
5. For user changes, build the affected Home Manager package on its native platform.

## Preview CI jobs

Run `BASE=$(git merge-base origin/main HEAD) python3 scripts/ci.py` after committing your changes. It prints the recipe and build targets for this platform. CI compares the proposed merge with the base revision.

All pull requests run the credential scan. Documentation alone skips builds. Code changes also run lint and fleet evaluation. For example, a Neovim keymap change runs the editor checks on Linux and macOS. A single host enrollment builds that host and tests secret editing.

For shared editor, shell, theme and agent changes, CI builds the feature checks. Run the affected home build locally before activation. Full profile builds also run weekly.

Shared policy changes, unrecognized paths, dependency updates, manual runs and the Wednesday schedule run the full suite. Keep the native target lists in `scripts/ci.py` current when adding checks.

## Build a user environment

On Linux, replace `thinkpad` with `office-server` or `home-server` to check a server.

```sh
nix build --no-link .#checks.x86_64-linux.home-thinkpad
```

On the Mac, run the following command.

```sh
nix build --no-link .#checks.aarch64-darwin.home-mbp
```

## Preview weekly cleanup

Before the first Mac activation, inspect the existing jobs with `sudo launchctl print system`. Identify any Nix cleanup schedule, including jobs that the current Nix installer manages. Resolve duplicate schedules before enabling the fleet job.

1. Run `nh clean all --keep 5 --no-gcroots --dry` on the target machine.
2. Check that the preview preserves the current generation and at least five generations per profile where available.
3. Confirm that the preview leaves project roots alone, including direnv environments and build results.

Only run `just clean` when you intend to remove old generations and collect unused store paths. A rollback cannot recover deleted generations.

On NixOS, the weekly timer keeps its last run time across root resets. If the machine was off when cleanup was due, systemd schedules one catch-up run after boot. Check `systemctl list-timers nh-clean.timer` and `journalctl -u nh-clean.service`.

On the Mac, inspect `/var/log/nh-clean.err` for errors from the weekly job.

## Review dependency updates

Open **Actions → Update fleet inputs** to run the Sunday update early. Choose `main`. Enter space-separated names from the flake inputs or leave the field blank for all inputs.

Each run starts from `main` and replaces the proposal on `automation/flake-lock`. Keep manual changes on a separate branch. The workflow needs permission to create pull requests under **Settings → Actions → General → Workflow permissions**.

Read the verification link in the pull request. The update workflow checks the proposed commit on both platforms before it posts the report. GitHub can also ask for approval to repeat those checks on the bot's pull request. Check the revision before merging. Deploy each host separately.

## Recover a file from a retired ThinkPad root

Mount the Btrfs top level read-only in a private directory. The names under `old_roots` start with the retirement time in Unix seconds.

```sh
top=$(sudo mktemp -d /run/inspect-root.XXXXXX)
device=$(findmnt -n -o SOURCE --nofsroot /)
sudo mount -t btrfs -o ro,subvolid=5 "$device" "$top"
sudo ls -1 "$top/old_roots"
```

Choose the timestamp and UUID from the listing. Replace the example paths with the file you need.

```sh
previous="$top/old_roots/TIMESTAMP-UUID"
sudo diff -u "$previous/etc/example.conf" /etc/example.conf
sudo install -m 0600 -o "$USER" "$previous/etc/example.conf" "$HOME/recovered.conf"
sudo umount "$top"
sudo rmdir "$top"
```

Review the recovered copy before restoring it. If the file belongs to a service, declare its persistence and permissions in that service's module. Keep private data out of Git. Test the root reset with `nix build --no-link -L .#checks.x86_64-linux.storage` on Linux.

## Build or activate this machine

Run `just build` on the target machine. Linux selects `thinkpad`, `home-server` or `office-server` from `hostname -s` and rejects other names. Apple silicon selects `mbp`.

Only run `just switch` when Curtis requests local activation on that machine. It invokes nh with interactive sudo. On a server, follow the [local service checks](docs/operations.md#rebuild-this-machine). Prefer remote deployment for changes that could interrupt access.

## Deploy a server

Only deploy when Curtis selects a revision and a server. Confirm the checkout with `git status --short` and `git rev-parse HEAD`. Start from a clean checkout on either laptop. Run `just deploy office-server` or `just deploy home-server` over the tailnet. Deploy and verify one server at a time.

The recipe checks the server name, evaluates the target and builds the deployment schema locally. The server builds its own system. Curtis enters the sudo password directly for activation. Deploy-rs requests rollback if activation fails or confirmation times out.

After confirmation the recipe checks T3 Code, Roborev and CLIProxyAPI over SSH. A failed service check leaves the confirmed generation active. Inspect the affected user service with `journalctl --user -u <service>` before continuing. Reverting a generation leaves persistent application data in place.
