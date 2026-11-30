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
*/
{ lib, pkgs, ... }:
let
  cyberdeck = import ../../packages/cyberdeck { inherit pkgs; };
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
    settings.Theme.CursorTheme = "oreo_spark_pink_cursors";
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
  ] (_: lockScreenHost);

  system.activationScripts.cyberdeckGreeterCache = ''
    rm -rf /var/lib/sddm/.cache/*/qmlcache
  '';
}
