{ mkCutefishDerivation, stdenvNoCC, gtk3, lib }:
mkCutefishDerivation {
  stdenv = stdenvNoCC;
  pname = "cutefish-icons";
  withPkgConfig = false;
  withGettext = false;
  extraNativeBuildInputs = [ gtk3 ];
  preFixup = ''find "$out" -xtype l -delete'';
  meta = { description = "Icon theme for the Cutefish desktop, based on Colloid"; license = lib.licenses.gpl3Plus; };
}
