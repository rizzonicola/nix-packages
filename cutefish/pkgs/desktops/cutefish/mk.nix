# Shared, pinned-source builder for the CuteFish packages.
{ lib, stdenv, fetchFromGitHub, cmake, ninja, pkg-config, gettext }:
let
  sources = import ./sources.nix;
  defaultStdenv = stdenv;
in
{
  pname,
  stdenv ? defaultStdenv,
  withPkgConfig ? true,
  withGettext ? true,
  extraNativeBuildInputs ? [ ],
  extraBuildInputs ? [ ],
  extraCmakeFlags ? [ ],
  meta ? { },
  ...
}@args:
let
  source = sources.${pname} or (throw "CuteFish source entry missing for ${pname}");
  extraAttrs = lib.removeAttrs args [
    "stdenv" "withPkgConfig" "withGettext" "extraNativeBuildInputs"
    "extraBuildInputs" "extraCmakeFlags" "meta" "pname"
    "version" "src" "nativeBuildInputs" "buildInputs" "cmakeFlags"
  ];
in
stdenv.mkDerivation (
  extraAttrs
  // {
    inherit pname;
    version = args.version or "1.0-unstable-${source.date}";
    src = args.src or (fetchFromGitHub {
      owner = "cutefishos";
      inherit (source) repo rev hash;
    });
    strictDeps = true;
    # Build these desktop components locally from the pinned source archives.
    allowSubstitutes = false;
    preferLocalBuild = true;
    nativeBuildInputs = [ cmake ninja ]
      ++ lib.optionals withPkgConfig [ pkg-config ]
      ++ lib.optionals withGettext [ gettext ]
      ++ extraNativeBuildInputs;
    buildInputs = extraBuildInputs;
    cmakeFlags = [
      (lib.cmakeBool "BUILD_TESTING" false)
      (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
      (lib.cmakeFeature "CMAKE_INSTALL_LIBEXECDIR" "libexec")
      (lib.cmakeFeature "CMAKE_INSTALL_SYSCONFDIR" "${placeholder "out"}/etc")
    ] ++ extraCmakeFlags;
    meta = {
      homepage = "https://cutefish.org/";
      license = lib.licenses.bsd3;
      platforms = lib.platforms.linux;
    } // meta;
  }
)
