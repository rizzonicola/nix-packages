# Standalone Ghostty virtual-terminal parsing library used by CuteFish Terminal.
{ lib, stdenv, fetchurl, runCommand, zig_0_17 }:
let
  version = "1.0.1";
  depsTarball = fetchurl {
    url = "https://release.files.ghostty.org/libghostty-vt/${version}/libghostty-vt-${version}-deps.tar.gz";
    hash = "sha256-kaThCWClK/W/SxWqKizdr/ionWzZA9MFW9pP0X3jNW0=";
  };
  deps = runCommand "libghostty-vt-${version}-deps" { } ''
    mkdir -p $out
    tar xzf ${depsTarball} -C $out --strip-components=1
  '';
  zigFlags = [ "--system" "${deps}" "-Dcpu=baseline" "-Doptimize=ReleaseFast" "-Dapp-runtime=none" "-Demit-lib-vt=true" ];
  zigTestFlags = [ "--system" "${deps}" "-Dcpu=baseline" "-Dapp-runtime=none" "-Demit-lib-vt=true" ];
in
stdenv.mkDerivation {
  pname = "cutefish-ghostty-vt";
  inherit version;
  src = fetchurl {
    url = "https://release.files.ghostty.org/libghostty-vt/${version}/libghostty-vt-${version}.tar.gz";
    hash = "sha256-Mz386XZB75tTa7ngiQethquqraUOj3QXtw2ShK3vN6o=";
  };
  strictDeps = true;
  allowSubstitutes = false;
  preferLocalBuild = true;
  nativeBuildInputs = [ zig_0_17 ];
  dontSetZigDefaultFlags = true;
  zigBuildFlags = zigFlags;
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    zig build test-lib-vt ${lib.escapeShellArgs zigTestFlags} --verbose
    runHook postCheck
  '';
  postInstall = ''
    rm -rf "$out/lib/libghostty-vt".so* "$out/lib/cmake" "$out/lib/pkgconfig"
    mkdir -p "$out/lib/pkgconfig"
    cat > "$out/lib/pkgconfig/cutefish-ghostty-vt.pc" <<'EOF'
    libdir=${placeholder "out"}/lib
    includedir=${placeholder "out"}/include

    Name: cutefish-ghostty-vt
    Description: libghostty-vt, static, for building Cutefish
    URL: https://github.com/ghostty-org/ghostty
    Version: ${version}
    Cflags: -I''${includedir} -DGHOSTTY_STATIC
    Libs: -L''${libdir} -lghostty-vt -lm
    EOF
  '';
  meta = { description = "Ghostty's VT parsing library, built statically for cutefish-terminal"; homepage = "https://github.com/ghostty-org/ghostty"; license = lib.licenses.mit; platforms = lib.platforms.unix; };
}
