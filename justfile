default:
    @just --list

check:
    python3 scripts/scan-credentials.py ci
    python3 scripts/test-scan-credentials.py
    nix flake check --all-systems --no-build --no-update-lock-file
    nix eval --raw .#darwinConfigurations.mbp.system.drvPath >/dev/null
    git ls-files -z '*.nix' | xargs -0 nixfmt --check
    statix check modules
    statix check flake.nix
    deadnix --fail flake.nix modules
    actionlint
    nix build --no-link --no-update-lock-file ".#checks.$(nix eval --impure --raw --expr builtins.currentSystem).agent-deployment"
    if [ "$(nix eval --impure --raw --expr builtins.currentSystem)" = x86_64-linux ]; then nix build --no-link --no-update-lock-file .#checks.x86_64-linux.roborev; fi

check-host host:
    #!/usr/bin/env bash
    set -eu
    case {{quote(host)}} in
        mbp) output=darwinConfigurations.mbp.system ;;
        thinkpad|office-server|home-server) output=nixosConfigurations.{{quote(host)}}.config.system.build.toplevel ;;
        *) echo "Unknown host" >&2; exit 1 ;;
    esac
    nix eval --raw ".#$output.drvPath"

update:
    nix flake update

clean:
    nh clean all --keep 5 --no-gcroots
