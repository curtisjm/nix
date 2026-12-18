{
  lib,
  runCommand,
  makeWrapper,
  bash,
  coreutils,
  findutils,
  gawk,
  gh,
  git,
  gnugrep,
  gnused,
  jq,
  nodejs,
  plannotator,
  python3,
  ripgrep,
  src,
  tailscale,
}:
let
  python = python3.withPackages (ps: [ ps.pyyaml ]);
  auditPath = lib.makeBinPath [
    coreutils
    findutils
    gawk
    gh
    git
    gnugrep
    gnused
    jq
    ripgrep
  ];
  gatePath = lib.makeBinPath [
    coreutils
    jq
    plannotator
    tailscale
  ];
in
runCommand "agent-bin"
  {
    nativeBuildInputs = [
      makeWrapper
      bash
      nodejs
      python
    ];
  }
  ''
    mkdir "$out"
    cp -R ${src}/. "$out/"
    chmod -R u+w "$out"
    patchShebangs "$out"
    wrapProgram "$out/gate" --prefix PATH : "${gatePath}"
    wrapProgram "$out/worktree-audit" --prefix PATH : "${auditPath}"
  ''
