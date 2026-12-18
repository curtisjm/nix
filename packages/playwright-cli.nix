{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs,
}:
let
  # @playwright/cli requires the exact same daily build of both libraries.
  browserVersion = "1.67.0-alpha-2026-12-17";
  playwright = fetchurl {
    url = "https://registry.npmjs.org/playwright/-/playwright-${browserVersion}.tgz";
    hash = "sha512-jj00ij7YPDBogv8AoxQwwf88fpXatfeDM/BJ3D7u+9i9/jQzvKJVvdqh7a8O7yQqmS2YpthvQRnwX2NPIKaYng==";
  };
  core = fetchurl {
    url = "https://registry.npmjs.org/playwright-core/-/playwright-core-${browserVersion}.tgz";
    hash = "sha512-LymChEMSLzy078m76/4pJppfkzZvLmxzh/B0HGxWD/c5sKZgFidW+FWrKTZLhgws1l+83xIWSbbBuKeoZ9bzgA==";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "playwright-cli";
  version = "0.1.27";
  src = fetchurl {
    url = "https://registry.npmjs.org/@playwright/cli/-/cli-${finalAttrs.version}.tgz";
    hash = "sha512-DME+yOl1kdojXje+0sOSUUNaH+/tcRD2mfOCpvS1S0vgRf+UMuq4u8phMCUUNLcfEk/S1e+Ho47S8y4OUgFm5Q==";
  };
  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/node_modules/"{playwright,playwright-core}
    cp -r . "$out/lib/"
    tar -xzf ${playwright} -C "$out/lib/node_modules/playwright" --strip-components=1
    tar -xzf ${core} -C "$out/lib/node_modules/playwright-core" --strip-components=1
    makeWrapper ${lib.getExe nodejs} "$out/bin/playwright-cli" \
      --set NO_UPDATE_NOTIFIER 1 --add-flags "$out/lib/playwright-cli.js"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    HOME="$TMPDIR" "$out/bin/playwright-cli" --version | grep -F '${finalAttrs.version}'
  '';
  meta = {
    mainProgram = "playwright-cli";
    license = lib.licenses.asl20;
    inherit (nodejs.meta) platforms;
  };
})
