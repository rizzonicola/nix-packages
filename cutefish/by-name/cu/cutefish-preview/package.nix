{ mkCutefishDerivation, cutefish-toolkit, cutefish-framework, libpng }:
mkCutefishDerivation {
  pname = "cutefish-preview";
  extraBuildInputs = [ cutefish-toolkit cutefish-framework libpng ];
  meta = { description = "Image and PDF viewer for the Cutefish desktop"; mainProgram = "cutefish-preview"; };
}
