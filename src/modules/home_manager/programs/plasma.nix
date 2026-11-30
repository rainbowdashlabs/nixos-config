/**
  The Cyberdeck look for the Plasma session, set through plasma-manager: the Cyberdeck colour
  scheme, Plasma style and window decoration, candy-icons recoloured to the palette, the oreo spark
  pink cursor (installed system-wide, where SDDM uses it too), the Cyberdeck login splash, and a
  Konsole profile with the Cyberdeck colours and a yellow cursor. The profile keeps Konsole's
  previous font, Hack 10, which plasma-manager requires to be named. The profile is a read-only link
  into the store: changes to it belong here, and Konsole can only save edits into a cloned profile.

  `LookAndFeelPackage` names the Cyberdeck look-and-feel package without applying it, which is
  how the logout dialog is found; applying it would reset hand-made choices on every login.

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
      colorScheme = "Cyberdeck";
      theme = "cyberdeck";
      windowDecorations = {
        library = "org.kde.kwin.aurorae";
        theme = "__aurorae__svg__cyberdeck";
      };
      iconTheme = "candy-icons-cyberdeck";
      cursor.theme = "oreo_spark_pink_cursors";
      splashScreen.theme = "dev.chojo.cyberdeck";
    };
    configFile = {
      kuriikwsfilterrc = lib.mkForce { };
      kdeglobals.KDE.LookAndFeelPackage = "dev.chojo.cyberdeck";
    };
  };

  programs.konsole = {
    enable = true;
    defaultProfile = "Cyberdeck";
    profiles.Cyberdeck = {
      colorScheme = "Cyberdeck";
      font = {
        name = "Hack";
        size = 10;
      };
      extraConfig."Cursor Options" = {
        UseCustomCursorColor = true;
        CustomCursorColor = "252,238,10";
      };
    };
  };
}
