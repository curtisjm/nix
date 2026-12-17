{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "vercel";
  version = "69.4.0";
  src = fetchurl {
    url = "https://registry.npmjs.org/@vercel/vc-native-darwin-arm64/-/vc-native-darwin-arm64-${finalAttrs.version}.tgz";
    hash = "sha512-3W5+xBtHxfo2Kampuv9TPW28LGHTXcrZ6u35JP7Oh8s8pFAdlgVlfGdX1EAtOU1urSsaehli1FxaUIGdg9fJfg==";
  };
  dontFixup = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 bin/vercel "$out/bin/vercel"
    ln -s vercel "$out/bin/vc"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    HOME="$TMPDIR" VERCEL_TELEMETRY_DISABLED=1 "$out/bin/vc" --version 2>&1 | grep -F '${finalAttrs.version}'
  '';
  meta = {
    mainProgram = "vercel";
    platforms = [ "aarch64-darwin" ];
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
