default:
    @just --list

check-scan:
    python3 scripts/scan-credentials.py ci

check-fast: check-scan
    python3 -B scripts/test-ci.py
    nix flake check --all-systems --no-build --no-update-lock-file
    nix eval --raw .#darwinConfigurations.mbp.system.drvPath >/dev/null
    git ls-files -z '*.nix' | xargs -0 nixfmt --check
    statix check modules
    statix check flake.nix
    deadnix --fail flake.nix modules
    actionlint

check-ci: check-fast
    python3 scripts/test-scan-credentials.py
    if [ "$(uname -s)" = Linux ]; then python3 scripts/test-provision.py; fi
    bash scripts/test-deploy

check: check-ci
    nix build --no-link --no-update-lock-file ".#checks.$(nix eval --impure --raw --expr builtins.currentSystem).agent-deployment"
    nix build --no-link --no-update-lock-file ".#checks.$(nix eval --impure --raw --expr builtins.currentSystem).agent-helpers"
    if [ "$(nix eval --impure --raw --expr builtins.currentSystem)" = x86_64-linux ]; then nix build --no-link --no-update-lock-file .#checks.x86_64-linux.roborev; fi
    if [ "$(nix eval --impure --raw --expr builtins.currentSystem)" = x86_64-linux ]; then nix build --no-link --no-update-lock-file .#checks.x86_64-linux.ssh; fi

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

build: (_local "build")

switch: (_local "switch")

_local action:
    #!/usr/bin/env bash
    set -eu
    system=$(nix eval --impure --raw --expr builtins.currentSystem)
    case "$system" in
        x86_64-linux)
            platform=os
            host=$(hostname -s)
            case "$host" in
                thinkpad|home-server|office-server) ;;
                *) echo "Unknown fleet host: $host" >&2; exit 1 ;;
            esac
            ;;
        aarch64-darwin) platform=darwin; host=mbp ;;
        *) echo "Unsupported platform: $system" >&2; exit 1 ;;
    esac
    nh "$platform" {{quote(action)}} --hostname "$host" --no-update-lock-file --elevation-strategy sudo .

deploy server:
    #!/usr/bin/env bash
    set -eu
    server={{quote(server)}}
    nodes=$(nix eval --no-update-lock-file --json .#deploy.nodes --apply builtins.attrNames)
    if ! jq -e --arg server "$server" 'index($server) != null' <<< "$nodes" >/dev/null; then
        echo "Unknown server: $server" >&2
        exit 1
    fi
    system=$(nix eval --impure --raw --expr builtins.currentSystem)
    case "$system" in
        x86_64-linux|aarch64-darwin) ;;
        *) echo "Unsupported platform: $system" >&2; exit 1 ;;
    esac
    nix eval --no-update-lock-file --raw ".#nixosConfigurations.$server.config.system.build.toplevel.drvPath" >/dev/null
    nix build --no-update-lock-file --no-link ".#checks.$system.deploy-schema"
    deploy --skip-checks ".#$server"
    if ! ssh -o ForwardAgent=no "curtis@$server" 'for service in t3code roborev cliproxyapi; do systemctl --user is-active "$service" || exit 1; done'; then
        echo "Deployment completed but service verification failed. Check $server before continuing." >&2
        exit 1
    fi
