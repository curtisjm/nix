{
  pkgs,
  themes,
  apps,
  default,
}:
let
  inherit (pkgs) lib;
  validId = id: builtins.match "[a-z0-9][a-z0-9-]*" id != null;
  opaque =
    surface:
    surface
    // lib.optionalAttrs (surface ? opacity) { opacity = 1.0; }
    // lib.optionalAttrs (surface ? blur) { blur = false; }
    // lib.optionalAttrs (surface ? mode) { mode = "solid"; };
  render =
    id: theme:
    let
      mode =
        transparency:
        let
          surfaces = lib.mapAttrs (_: s: if transparency then s else opaque s) theme.appearance.surfaces;
          entry =
            wallpaper: image:
            let
              filename = "wallpaper.${lib.last (lib.splitString "." (baseNameOf image))}";
              selected = theme // {
                inherit surfaces wallpaper filename;
              };
              dir = "${id}/${lib.boolToString transparency}/${wallpaper}";
              fragments = lib.concatMapAttrs (_: app: app.render selected) apps;
            in
            lib.mapAttrs' (
              name: contents: lib.nameValuePair "${dir}/${name}" (pkgs.writeText name contents)
            ) fragments
            // {
              "${dir}/${filename}" = image;
            };
        in
        lib.concatMapAttrs entry theme.wallpapers;
    in
    assert validId id;
    assert theme.wallpapers != { } && lib.all validId (builtins.attrNames theme.wallpapers);
    assert builtins.length theme.roles.ansi == 16;
    assert lib.all (x: builtins.match "#[a-fA-F0-9]{6}" x != null) (
      lib.flatten (lib.attrValues theme.roles)
    );
    mode true // mode false;
  hooks = lib.mapAttrs (name: app: {
    inherit (app) events;
    command = pkgs.writeShellScript "reload-${name}" ''
      set -eu
      ${app.reload}
    '';
  }) (lib.filterAttrs (_: app: app.reload != "") apps);
in
assert themes ? ${default};
pkgs.linkFarm "theme-catalog" (
  lib.concatMapAttrs render themes
  // {
    "catalog.json" = pkgs.writeText "catalog.json" (builtins.toJSON { inherit default hooks; });
  }
)
