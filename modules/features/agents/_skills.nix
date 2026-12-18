{
  lib,
  personal,
  upstreams,
}:
let
  select =
    source:
    { root, names }:
    map (
      name:
      let
        directory = root + "/${name}";
      in
      if builtins.match "[a-zA-Z0-9][a-zA-Z0-9._-]*" name == null then
        throw "Invalid skill directory '${name}' from ${source}"
      else if
        !builtins.pathExists directory
        || builtins.readFileType directory != "directory"
        || (builtins.readDir directory)."SKILL.md" or null != "regular"
      then
        throw "Missing skill ${source}/${name}/SKILL.md in ${toString root}"
      else
        { inherit name source directory; }
    ) names;

  local = select "agents/skills" {
    root = personal;
    names = builtins.attrNames (
      lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir personal)
    );
  };
  entries = local ++ lib.concatLists (lib.mapAttrsToList select upstreams);
  byName = builtins.groupBy (entry: entry.name) entries;
  unique =
    name: matches:
    if builtins.length matches != 1 then
      throw "Duplicate skill '${name}' from ${lib.concatMapStringsSep ", " (entry: entry.source) matches}"
    else
      lib.nameValuePair name (
        builtins.path {
          path = (builtins.head matches).directory;
          inherit name;
        }
      );
in
lib.mapAttrs' unique byName
