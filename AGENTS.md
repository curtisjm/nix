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

On the Mac, inspect `/var/log/nh-clean.err` for errors from the weekly job.

## Review dependency updates

Open **Actions → Update fleet inputs** to run the Sunday update early. Choose `main`. Enter space-separated names from the flake inputs or leave the field blank for all inputs.

Each run starts from `main` and replaces the proposal on `automation/flake-lock`. Keep manual changes on a separate branch. The workflow needs permission to create pull requests under **Settings → Actions → General → Workflow permissions**.

Read the verification link in the pull request. The update workflow checks the proposed commit on both platforms before it posts the report. GitHub can also ask for approval to repeat those checks on the bot's pull request. Check the revision before merging. Deploy each host separately.
