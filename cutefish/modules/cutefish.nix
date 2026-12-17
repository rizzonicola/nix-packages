# CuteFish Wayland desktop module.
# Vendored from mio-aotearoa/nurpkgs at commit 86831fe3f90cd06443e8741a2bdec18b2f6c1eaa.
# The session is registered with the system's existing display manager.
{
  config,
  lib,
  pkgs,
  utils,
  ...
}:

let
  cfg = config.services.desktopManager.cutefish;
  cu =
    if pkgs ? cutefish-core && pkgs ? cutefish-compositor && pkgs ? xdg-desktop-portal-cutefish then
      pkgs
    else
      pkgs.callPackage ../pkgs/desktops/cutefish/scope.nix { };

  corePackages = [
    cu.cutefish-core
    cu.cutefish-compositor
    cu.cutefish-filemanager
    cu.cutefish-settings
    cu.cutefish-qt-plugins
    cu.cutefish-icons
    cu.cutefish-wallpapers
  ];

  optionalPackages = [
    cu.cutefish-preview
    cu.cutefish-terminal
    cu.cutefish-text-editor
    cu.cutefish-video-player
    cu.cutefish-calendar
    cu.cutefish-system-monitor
    cu.cutefish-calculator
    cu.cutefish-clock
    cu.cutefish-disk-utility
  ];
in
{
  imports = [
    (lib.mkRemovedOptionModule [ "services" "desktopManager" "cutefish" "package" ] ''
      The CuteFish module installs the shell and its default applications itself.
      Drop an application with environment.cutefish.excludePackages.
    '')
  ];

  options = {
    services.desktopManager.cutefish.enable = lib.mkEnableOption "CuteFish Wayland desktop (https://cutefish.org/)";

    services.desktopManager.cutefish.ddcBrightness = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Load i2c-dev for external monitor brightness control (DDC/CI).";
    };

    environment.cutefish.excludePackages = lib.mkOption {
      description = "Default CuteFish applications to exclude from the system environment.";
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.cutefish-video-player ]";
    };
  };

  config = lib.mkIf cfg.enable {
    warnings = lib.optional (!config.services.displayManager.enable) ''
      services.desktopManager.cutefish.enable registers the CuteFish Wayland session.
      Enable an existing display manager such as SDDM, GDM or LightDM to log in to it.
    '' ++ lib.optional (!config.users.mutableUsers) ''
      services.desktopManager.cutefish: users.mutableUsers is false, so changing
      passwords from CuteFish Settings is unavailable.
    '';

    services.displayManager.sessionPackages = [ cu.cutefish-core ];
    services.displayManager.defaultSession = lib.mkDefault "cutefish-wayland";

    environment.systemPackages =
      corePackages
      ++ utils.removePackagesByName optionalPackages config.environment.cutefish.excludePackages
      ++ [
        pkgs.adwaita-icon-theme
        pkgs.hwdata
        pkgs.shared-mime-info
        pkgs.xkeyboard-config
        pkgs.xdg-user-dirs
        pkgs.xdg-utils
      ];

    environment.pathsToLink = [
      "/etc/xdg/autostart"
      "/share/backgrounds"
      "/share/hwdata"
      "/share/thumbnailers"
      "/share/cutefish"
      "/share/wayland-sessions"
      "/share/X11/xkb"
    ];

    services.graphical-desktop.enable = true;
    qt.enable = lib.mkDefault true;
    hardware.graphics.enable = lib.mkDefault true;
    programs.xwayland.enable = lib.mkDefault true;
    xdg.icons.enable = true;

    services.udev.packages = [ cu.cutefish-core ];
    services.dbus.packages = [ cu.cutefish-core ];

    # Both services write to FHS paths (/Applications, /usr/lib/locale,
    # /etc/locale.gen) that do not exist on NixOS. Applications are managed
    # declaratively and locales by i18n.supportedLocales, so keep the
    # privileged D-Bus services disabled instead of exposing root daemons
    # that cannot work.
    systemd.suppressedSystemUnits = [
      "cutefish-applications-folder.service"
      "cutefish-locales.service"
    ];

    # Fingerprint integration is available only when the host enables fprintd.
    # Do not silently enable a new authentication service as a side effect.
    services.fprintd.enable = lib.mkDefault false;
    services.fprintd.enablePam = lib.mkDefault false;
    systemd.packages = [ cu.cutefish-core ];

    systemd.user.targets.graphical-session = {
      description = "CuteFish graphical session";
      documentation = [ "man:systemd.special(7)" ];
    };

    systemd.user.services.cutefish-graphical-session = {
      description = "Activate the CuteFish graphical session target";
      wants = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.coreutils}/bin/true";
        RemainAfterExit = true;
      };
    };

    security.polkit.enable = true;
    security.pam.services.cutefish-auth = {
      startSession = false;
      setEnvironment = false;
    };

    security.pam.services.cutefish-auth-fingerprint = lib.mkIf config.services.fprintd.enable {
      startSession = false;
      setEnvironment = false;
      useDefaultRules = false;
      rules = {
        auth.fprintd = {
          order = 100;
          control = "required";
          modulePath = "${config.services.fprintd.package}/lib/security/pam_fprintd.so";
          settings = {
            max-tries = 1;
            timeout = 20;
          };
        };
        account.unix = {
          order = 100;
          control = "required";
          modulePath = config.security.pam.pam_unixModulePath;
        };
      };
    };

    services.accounts-daemon.enable = lib.mkDefault true;
    services.udisks2.enable = lib.mkDefault true;
    services.upower.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.gnome.gnome-keyring.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    networking.networkmanager.enable = lib.mkDefault true;

    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
      wireplumber.enable = lib.mkDefault true;
    };

    boot.kernelModules = lib.optional cfg.ddcBrightness "i2c-dev";

    boot.plymouth = lib.mkIf config.boot.plymouth.enable {
      themePackages = lib.mkAfter [ cu.cutefish-plymouth-theme ];
      theme = lib.mkDefault "cutefish-logo";
    };

    fonts.packages = [
      pkgs.inter
      pkgs.noto-fonts
      pkgs.noto-fonts-color-emoji
      pkgs.dejavu_fonts
    ];

    fonts.fontconfig.confPackages = [ cu.cutefish-core ];

    xdg.portal = {
      enable = true;
      extraPortals = [
        cu.xdg-desktop-portal-cutefish
        pkgs.xdg-desktop-portal-gtk
      ];
      configPackages = lib.mkDefault [ cu.xdg-desktop-portal-cutefish ];
    };
  };
}
