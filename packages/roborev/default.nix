{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
}:
let
  releases = {
    x86_64-linux = {
      platform = "linux_amd64";
      hash = "sha256-mfsLW/hsxREVxpkSw1/80M6gtgJChkAjKnkS8mb/Pk8=";
    };
    aarch64-darwin = {
      platform = "darwin_arm64";
      hash = "sha256-aWEhkLFzjvCl/zexnOyWU1l9eOi/2zq8FsYIPln7O3g=";
    };
  };
  inherit (releases.${stdenvNoCC.hostPlatform.system}) platform hash;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "roborev";
  version = "0.79.0";
  src = fetchurl {
    url = "https://github.com/kenn-io/roborev/releases/download/v${finalAttrs.version}/roborev_${finalAttrs.version}_${platform}.tar.gz";
    inherit hash;
  };
  sourceRoot = ".";
  dontStrip = true;
  dontFixup = stdenvNoCC.hostPlatform.isDarwin;
  nativeBuildInputs = lib.optional stdenvNoCC.hostPlatform.isLinux autoPatchelfHook;
  installPhase = ''
    runHook preInstall
    install -Dm755 roborev "$out/bin/roborev"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    HOME="$TMPDIR" "$out/bin/roborev" version | grep -F '${finalAttrs.version}'
  '';
  meta = {
    mainProgram = "roborev";
    license = lib.licenses.mit;
    platforms = builtins.attrNames releases;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
