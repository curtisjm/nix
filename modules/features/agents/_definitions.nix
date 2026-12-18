lib:
let
  root = ../../../agents/definitions;
in
lib.mapAttrs (name: _: import (root + "/${name}")) (
  lib.filterAttrs (_: type: type == "directory") (builtins.readDir root)
)
