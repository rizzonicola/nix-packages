{
  mkCutefishDerivation, cutefish-toolkit, fetchgit, fetchurl, fetchzip, fontconfig,
  freetype, harfbuzz, icu, libpng, pipewire, systemd, lcms2, openjpeg,
  libjpeg, zlib, libhwy, abseil-cpp,
}:
let
  pdfiumSrc = fetchgit {
    url = "https://pdfium.googlesource.com/pdfium";
    rev = "99da130a26ad610843d041a509efd8ea68cc05b7";
    sparseCheckout = [ "constants" "core" "fpdfsdk" "fxjs" "public" "third_party/agg23" "third_party/bigint" "third_party/freetype" ];
    hash = "sha256-sVBWyzzQm5NtKZxAWtMjBP8U9sGZwoxGbU2psPaQ9Rg=";
  };
  buildConfig = fetchurl {
    url = "https://chromium.googlesource.com/chromium/src/build/+/0c62137b8623a3fab2c6aa5d7c94f719b3aa31f6/build_config.h?format=TEXT";
    hash = "sha256-sSjSl4TYYe45m6czqSOITfr27dJU3KKOlkJOwZfAxZc=";
  };
  buildflag = fetchurl {
    url = "https://chromium.googlesource.com/chromium/src/build/+/0c62137b8623a3fab2c6aa5d7c94f719b3aa31f6/buildflag.h?format=TEXT";
    hash = "sha256-d/vJhIspkZ52oVSunPK3kVv0aDypQtFrQ+Q6f50fAH4=";
  };
  dragonbox = fetchzip {
    stripRoot = false;
    url = "https://chromium.googlesource.com/external/github.com/jk-jeon/dragonbox/+archive/beeeef91cf6fef89a4d4ba5e95d47ca64ccb3a44/include.tar.gz";
    hash = "sha256-lxiyxniBqEZ9gDht4bTpcixTDyOTRdg2lVtde6rNhZs=";
  };
  fastFloat = fetchzip {
    stripRoot = false;
    url = "https://chromium.googlesource.com/external/github.com/fastfloat/fast_float/+archive/42f254836ee416ffcf2f4e6576260003ac33d48c/include.tar.gz";
    hash = "sha256-dK4Okt1vVvl7jMykUrASdpjjhVKvSX7mImhhc4ObdeI=";
  };
in
mkCutefishDerivation {
  pname = "cutefish-framework";
  postPatch = ''
    substituteInPlace clients/networkmanager/vpn_utils.cpp \
      --replace-fail '{"/etc/NetworkManager/VPN", "/usr/lib/NetworkManager/VPN"}' '{"/etc/NetworkManager/VPN", "/run/current-system/sw/lib/NetworkManager/VPN", "/usr/lib/NetworkManager/VPN"}'
    substituteInPlace clients/accounts/account_picture.h \
      --replace-fail '"/usr/share/cutefish/avatars"' '"/run/current-system/sw/share/cutefish/avatars"'
  '';
  preConfigure = ''
    mkdir -p third_party/pdfium-deps/build
    cp -a ${pdfiumSrc}/. third_party/pdfium
    chmod -R u+w third_party/pdfium
    base64 -d ${buildConfig} > third_party/pdfium-deps/build/build_config.h
    base64 -d ${buildflag} > third_party/pdfium-deps/build/buildflag.h
    mkdir -p third_party/pdfium-deps/dragonbox/include third_party/pdfium-deps/fast_float/include
    cp -r ${dragonbox}/. third_party/pdfium-deps/dragonbox/include/
    cp -r ${fastFloat}/. third_party/pdfium-deps/fast_float/include/
    chmod -R u+w third_party/pdfium-deps
  '';
  extraBuildInputs = [ cutefish-toolkit fontconfig freetype harfbuzz icu libpng pipewire systemd lcms2 openjpeg libjpeg zlib libhwy abseil-cpp ];
  meta = { description = "System-service clients, file operations and PDF documents for the Cutefish desktop"; };
}
