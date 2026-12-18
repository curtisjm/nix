{
  perSystem =
    { pkgs, ... }:
    let
      tailscale = pkgs.writeShellScriptBin "tailscale" ''
        [[ "$*" == "status --json" ]] || exit 1
        printf '{"Self":{"DNSName":"%s"}}\n' "$dns"
      '';
      plannotator = pkgs.writeShellScriptBin "plannotator" ''
        [[ $PLANNOTATOR_PORT == 41173 && $# == 5 && $1 == annotate && $2 == "$plan" &&
            $3 == --tailscale && $4 == --gate && $5 == --json ]] || exit 1
        touch invoked
        echo '{"approved":true}'
      '';
      bin = pkgs.callPackage ../features/agents/_helpers.nix {
        src = ../../agents/bin;
        git = pkgs.writeShellScriptBin "git" ''
          if [[ $1 == -C ]]; then shift 2; fi
          case "$*" in
            "rev-parse --git-dir") echo .git ;;
            "rev-parse --verify --quiet main^{commit}") echo abc ;;
            "worktree list --porcelain") printf 'worktree %s\n\n' "$PWD" "$PWD/topic branch" ;;
            "rev-parse HEAD") echo abc ;;
            "log -1 --format=%ct HEAD") echo 0 ;;
            "merge-base --is-ancestor abc main") [[ -z "$closed" ]] ;;
            "status --porcelain") if [[ -z "$closed" ]]; then echo ' M tracked'; fi ;;
            "symbolic-ref --quiet --short HEAD") echo topic ;;
            *) exit 1 ;;
          esac
        '';
        gh = pkgs.writeShellScriptBin "gh" ''
          if [[ -n "$closed" ]]; then
            echo '[{"number":42,"state":"CLOSED","headRefName":"topic"}]'
            exit
          fi
          echo '[{"number":42,"state":"OPEN","headRefName":"topic"}]'
        '';
      };
    in
    {
      checks.agent-helpers = pkgs.runCommand "agent-helpers-test" { } ''
        export HOME="$TMPDIR/home"
        mkdir -p "$HOME" "demo task" "unrelated/topic branch"
        export plan="$(pwd -P)/demo task/plan.md"
        touch "$plan"
        cd unrelated
        (
          export PATH=${bin}:${tailscale}/bin:${plannotator}/bin
          ${pkgs.nodejs}/bin/node --test ${./check-plan.test.mjs}
          check-skill ${./_agent-fixtures/first/skills}/personal
          if dns= gate "$plan"; then exit 1; fi
          export dns=fixture.example.ts.net.
          url=https://fixture.example.ts.net:41173
          test "$(gate --url "$plan")" = "$url"
          test ! -e invoked
          test "$(gate "$plan" 2>review)" = '{"approved":true}'
          test -e invoked
          test "$(<review)" = "Review at $url"
          worktree-audit -b main . >audit
          closed=1 worktree-audit -b main . >closed-audit
        )
        grep -F $'YES\twip:1\tno-remote\t#42/open\t-\thold-wip\t'"$PWD/topic branch" audit
        grep -F $'no\tclean\tno-remote\t#42/closed\t-\treview\t'"$PWD/topic branch" closed-audit
        touch "$out"
      '';
    };
}
