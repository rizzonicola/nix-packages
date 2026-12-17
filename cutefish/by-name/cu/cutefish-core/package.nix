{
  mkCutefishDerivation, cutefish-toolkit, cutefish-framework, systemd, icu,
  fontconfig, wayland, wayland-protocols, wayland-scanner, mesa, libgbm,
  libglvnd, libdrm, ffmpeg, libva, pipewire,
}:
mkCutefishDerivation {
  pname = "cutefish-core";
  postPatch = ''
    # Reef is managed declaratively by the NixOS module.
    substituteInPlace cutefish-services/bundlerunner/bundlerunner.h \
      --replace-fail 'm_installable = true' 'm_installable = false'
    substituteInPlace session/cutefish-wayland-session \
      --replace-fail 'exec /usr/bin/cutefish-session "$@"' 'exec "$(dirname "$(readlink -f "$0")")/cutefish-session" "$@"'
    substituteInPlace session/cutefish-wayland.desktop \
      --replace-fail 'Exec=/usr/bin/cutefish-wayland-session' "Exec=$out/bin/cutefish-wayland-session" \
      --replace-fail 'TryExec=/usr/bin/cutefish-compositor' 'TryExec=cutefish-compositor'
    # Fixed system-profile path: never resolve the compositor via ~/.local/bin or PATH.
    substituteInPlace session/processmanager.cpp \
      --replace-fail '"/usr/bin/cutefish-compositor"' '"/run/current-system/sw/bin/cutefish-compositor"'
    substituteInPlace session/CMakeLists.txt \
      --replace-fail 'DESTINATION /usr/lib/systemd/user/xdg-document-portal.service.d' 'DESTINATION lib/systemd/user/xdg-document-portal.service.d'
    substituteInPlace session/application.cpp \
      --replace-fail 'setenv("XDG_DATA_DIRS", "/usr/local/share/:/usr/share/", 1);' 'setenv("XDG_DATA_DIRS", "/run/current-system/sw/share:/usr/local/share/:/usr/share/", 1);' \
      --replace-fail 'setenv("XDG_CONFIG_DIRS", "/etc/xdg", 1);' 'setenv("XDG_CONFIG_DIRS", "/run/current-system/sw/etc/xdg:/etc/xdg", 1);' \
      --replace-fail 'return name == "DISPLAY" || name == "XAUTHORITY" || name == "WAYLAND_DISPLAY"' 'return name == "PATH" || name == "DISPLAY" || name == "XAUTHORITY" || name == "WAYLAND_DISPLAY"' \
      --replace-fail 'runSync(systemctl, {"--user", "unset-environment", "GTK_IM_MODULE", "QT_IM_MODULE", "LC_ALL"});' 'runSync(systemctl, {"--user", "unset-environment", "GTK_IM_MODULE", "QT_IM_MODULE", "LC_ALL"}); runSync(systemctl, {"--user", "start", "cutefish-graphical-session.service"});'
    # NixOS ships polkit's PAM helper without setuid root, so the process
    # fallback can never work. Use the systemd socket helper only and fail
    # closed with a clear error when the socket is unavailable.
    substituteInPlace polkit-agent/authsession.cpp \
      --replace-fail 'if (::stat(s_helperSocketPath.c_str(), &status) != 0 || !connectSocket(user))
            startProcess(user);' 'if (::stat(s_helperSocketPath.c_str(), &status) != 0 || !connectSocket(user)) {
        CF_WARNING(log()) << "Cannot connect to" << s_helperSocketPath
                          << "- polkit agent helper socket unavailable";
        EventLoop::current()->post([this, alive = std::weak_ptr<bool>(m_alive)] {
            if (alive.lock())
                finish(false);
        });
    }'
    substituteInPlace cutefish-services/appearance/wallpapermanager.cpp \
      --replace-fail '/usr/share/backgrounds/cutefishos/default.jpg' '/run/current-system/sw/share/backgrounds/cutefishos/default.jpg'
    substituteInPlace cutefish-services/schedule/scheduleutils.cpp \
      --replace-fail '{"/usr/share/zoneinfo/zone1970.tab", "/usr/share/zoneinfo/zone.tab"}' '{"/etc/zoneinfo/zone1970.tab", "/etc/zoneinfo/zone.tab", "/usr/share/zoneinfo/zone1970.tab", "/usr/share/zoneinfo/zone.tab"}'
  '';
  extraNativeBuildInputs = [ wayland-scanner ];
  extraBuildInputs = [ cutefish-toolkit cutefish-framework systemd icu fontconfig wayland wayland-scanner wayland-protocols mesa libgbm libglvnd libdrm ffmpeg libva pipewire ];
  passthru.providedSessions = [ "cutefish-wayland" ];
  meta = { description = "Session, system services, polkit agent and screen recorder for the Cutefish desktop"; mainProgram = "cutefish-wayland-session"; };
}
