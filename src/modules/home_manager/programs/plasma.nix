/**
  The Cyberdeck look for the Plasma session, set through plasma-manager: candy-icons recoloured to
  the palette, the oreo spark pink cursor (installed system-wide, where SDDM uses it too) and the
  Cyberdeck login splash.

  `overrideConfig` stays off, so panels, shortcuts and everything else set in System Settings are
  left alone. plasma-manager's web search module would rewrite `kuriikwsfilterrc` with its defaults
  on every activation and undo choices made in System Settings, so that file is not managed. The
  lock screen is not set here: kscreenlocker takes it from the shell package named in
  `PLASMA_DEFAULT_SHELL` (see the system's cyberdeck feature).
*/
{ lib, pkgs, ... }:
let
  candyIcons = import ../../../packages/candy-icons-cyberdeck { inherit pkgs; };
in
{
  home.packages = [ candyIcons ];

  programs.plasma = {
    enable = true;
    workspace = {
      iconTheme = "candy-icons-cyberdeck";
      cursor.theme = "oreo_spark_pink_cursors";
      splashScreen.theme = "dev.chojo.cyberdeck";
    };
    configFile.kuriikwsfilterrc = lib.mkForce { };
  };
}
