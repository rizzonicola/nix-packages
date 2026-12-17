{ lib, mkCutefishDerivation, cutefish-toolkit, icu, mpv }:
mkCutefishDerivation {
  pname = "cutefish-video-player";
  extraBuildInputs = [ cutefish-toolkit icu mpv ];
  postFixup = ''patchelf --add-rpath ${lib.makeLibraryPath [ mpv ]} "$out/bin/cutefish-video-player"'';
  meta = { description = "Video player for the Cutefish desktop, using libmpv"; mainProgram = "cutefish-video-player"; };
}
