# Check a fleet change

Keep private keys, credentials, and local account data outside this public repository. Do not switch a system or deploy to verify a change.

1. Open the affected host under `modules/hosts`. Follow its imports into `modules/roles`.
2. Stage new files by name so the flake can see them.
3. Run `git ls-files -z '*.nix' | xargs -0 nix fmt -- --check`.
4. Run `nix flake check --all-systems --no-build` to evaluate both platforms.
5. Evaluate the Mac system explicitly with `nix eval --raw .#darwinConfigurations.mbp.system.drvPath`.
6. For user changes, build the affected Home Manager package on its native platform.

## Build a user environment

On Linux, replace `thinkpad` with `cm-server` or `home-server` to check a server.

```sh
nix build --no-link .#checks.x86_64-linux.home-thinkpad
```

On the Mac, run the following command.

```sh
nix build --no-link .#checks.aarch64-darwin.home-mbp
```
