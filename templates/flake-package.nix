{ lib, upstreamFlakes, ... }:

let
  source = builtins.fromJSON (builtins.readFile ./flake-source.json);
  upstream = builtins.getAttr source.input upstreamFlakes;
  package = builtins.foldl' (attrs: name: builtins.getAttr name attrs)
    upstream
    (lib.splitString "." source.attribute);
in
package.overrideAttrs (old: {
  meta = (old.meta or { }) // {
    sourceProvenance = (old.meta or { }).sourceProvenance or [ lib.sourceTypes.fromSource ];
  };
})
