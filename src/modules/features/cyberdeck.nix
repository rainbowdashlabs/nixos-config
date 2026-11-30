/**
  The Cyberdeck look on every host: the Plymouth boot splash with a quiet boot, the SDDM greeter
  theme, the look-and-feel package with the login splash, the lock screen, the colour schemes and
  the Orbitron and Rajdhani fonts. The boot runs on the systemd initrd, so `quiet` alone keeps it
  silent. Fontconfig scans every directory of a font package, and the theme package carries its
  fonts again inside each QML theme, so only its `share/fonts` is handed to fontconfig.

  kscreenlocker takes its lock screen from the Plasma shell package named in
  `PLASMA_DEFAULT_SHELL`. plasmashell reads the same variable, so it is set only for the services
  that start the lock screen greeter: KWin on Wayland and X11, and ksmserver. Their other children
  inherit it too, such as X11 apps ksmserver restores; a `plasmashell --replace` run from one of them
  would load the lock-only shell, and `systemctl --user restart plasma-plasmashell` restores it.
  The units come from the Plasma packages, so the variable is added as a raw drop-in: a service
  definition would also set NixOS's minimal default PATH for them.

  Qt caches compiled QML by path and modification time. Store files all carry the same time and the
  greeter theme is loaded through the stable /run/current-system path, so the greeter's cache is
  cleared on every activation; otherwise an updated theme would keep showing its old version. The
  splash and the lock screen resolve their packages to the real store path, where Qt does not cache.

  SDDM's X11 greeter defaults to Qt's virtual keyboard as input method, which opens a touch keyboard
  whenever the password field takes focus, so the input method is switched off.

  Both splashes are part of the show and stay up longer than the machines need. The boot hold keeps
  Plymouth on screen until it has run for eight seconds, then fills the bar with the `online` status
  and holds it for two more before the greeter starts. The login splash runs a ksplashqml that stays
  for at least nine seconds.
*/
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cyberdeck = import ../../packages/cyberdeck { inherit pkgs; };
  ksplashqml = import ../../packages/ksplashqml-hold { inherit pkgs; };
  splashHold = pkgs.writeShellScript "cyberdeck-splash-hold" ''
    pid=$(cat /run/plymouth/pid)
    while [ "$(${pkgs.procps}/bin/ps -o etimes= -p "$pid" | tr -d ' ')" -lt 8 ] 2>/dev/null; do
      sleep 0.25
    done
    ${config.boot.plymouth.package}/bin/plymouth update --status=online
    sleep 2
  '';
  cyberdeckFonts = pkgs.runCommand "cyberdeck-fonts" { } ''
    mkdir -p $out/share
    ln -s ${cyberdeck}/share/fonts $out/share/fonts
  '';
  lockScreenHost = {
    overrideStrategy = "asDropin";
    text = ''
      [Service]
      Environment=PLASMA_DEFAULT_SHELL=dev.chojo.cyberdeck
    '';
  };
in
{
  environment.systemPackages = [
    cyberdeck
    pkgs.oreo-cursors-plus
  ];

  fonts.packages = [ cyberdeckFonts ];

  services.displayManager.sddm = {
    theme = "cyberdeck";
    settings.General.InputMethod = "";
    settings.Theme.CursorTheme = "oreo_spark_pink_cursors";
  };

  systemd.services.cyberdeck-splash-hold = {
    description = "Keep the boot splash on screen for its full animation";
    wantedBy = [ "multi-user.target" ];
    before = [
      "plymouth-quit.service"
      "plymouth-quit-wait.service"
      "display-manager.service"
    ];
    unitConfig.ConditionPathExists = "/run/plymouth/pid";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = splashHold;
    };
  };

  boot.plymouth = {
    enable = true;
    themePackages = [ cyberdeck ];
    theme = "cyberdeck";
  };
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "rd.udev.log_level=3"
    "udev.log_priority=3"
  ];

  systemd.user.units = lib.genAttrs [
    "plasma-kwin_wayland.service"
    "plasma-kwin_x11.service"
    "plasma-ksmserver.service"
  ] (_: lockScreenHost)
  // {
    "plasma-ksplash.service" = {
      overrideStrategy = "asDropin";
      text = ''
        [Service]
        ExecStart=
        ExecStart=${ksplashqml}/bin/ksplashqml
      '';
    };
  };

  system.activationScripts.cyberdeckGreeterCache = ''
    rm -rf /var/lib/sddm/.cache/*/qmlcache
  '';
}
