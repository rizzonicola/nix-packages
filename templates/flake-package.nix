{ lib, ... }@args:

let
  source = builtins.fromJSON (builtins.readFile ./flake-source.json);
  upstream = builtins.getAttr source.input args;
  package = builtins.foldl' builtins.getAttr upstream (lib.splitString "." source.attribute);
in
package.overrideAttrs (old: {
  meta = (old.meta or { }) // {
    sourceProvenance = (old.meta or { }).sourceProvenance or [ lib.sourceTypes.fromSource ];
  };
})
