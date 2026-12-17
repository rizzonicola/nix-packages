{
  mkCutefishDerivation, cutefish-toolkit, cutefish-framework, icu, fuse3,
  libssh, samba, libmtp, systemd, zlib, bzip2, xz, lzfse, libzip, libarchive,
}:
mkCutefishDerivation {
  pname = "cutefish-filemanager";
  postPatch = ''
    # NixOS administrators are in wheel; the upstream rule hardcodes sudo.
    substituteInPlace data/60-cutefish-filemanager.rules \
      --replace-fail 'subject.isInGroup("sudo")' 'subject.isInGroup("wheel")'
  '';
  extraBuildInputs = [ cutefish-toolkit cutefish-framework icu fuse3 libssh samba libmtp systemd zlib bzip2 xz lzfse libzip libarchive ];
  meta = { description = "File manager for the Cutefish desktop; also draws the desktop icons"; mainProgram = "cutefish-filemanager"; };
}
