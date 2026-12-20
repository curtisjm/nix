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
      };
    in
    {
      checks.agent-helpers = pkgs.runCommand "agent-helpers-test" { } ''
        export HOME="$TMPDIR/home"
        mkdir -p "$HOME" "demo task" unrelated
        export plan="$(pwd -P)/demo task/plan.md"
        touch "$plan"
        cd unrelated
        (
          export PATH=${bin}:${tailscale}/bin:${plannotator}/bin
          ${pkgs.nodejs}/bin/node --test ${./check-plan.test.mjs}
          if dns= gate "$plan"; then exit 1; fi
          export dns=fixture.example.ts.net.
          url=https://fixture.example.ts.net:41173
          test "$(gate --url "$plan")" = "$url"
          test ! -e invoked
          test "$(gate "$plan" 2>review)" = '{"approved":true}'
          test -e invoked
          test "$(<review)" = "Review at $url"
        )
        touch "$out"
      '';
    };
}
