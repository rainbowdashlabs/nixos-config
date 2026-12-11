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

  The Cyberdeck desktop widgets are placed by a startup script that plasma-manager runs at login
  once per change of a desktop script: on every desktop it replaces the Cyberdeck widgets with the
  identity block in the top left corner and the clock in the top right of the area the screen's
  panels leave free. Widgets moved or removed by hand stay that way until a desktop script changes.
  A widget that cannot be created fails the script, so it runs again at the next login.

  Spectacle is excluded from session restore: it stays resident after a capture, so it would be
  restored on the next login and open its region selection right away. On Wayland the fallback
  session save matches the exclusions against the full app ID, desktop file suffix included.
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
    session.sessionRestore.excludeApplications = [
      "spectacle"
      "org.kde.spectacle"
      "org.kde.spectacle.desktop"
    ];
    startup.desktopScript.cyberdeck_widgets = {
      priority = 4;
      text = ''
        const margin = 48;
        const ident = { name: "dev.chojo.cyberdeck.ident", width: 600, height: 168 };
        const clock = { name: "dev.chojo.cyberdeck.clock", width: 344, height: 168 };

        const panelThickness = (screen, location) => panels()
          .filter(panel => panel.screen === screen && panel.location === location)
          .reduce((thickness, panel) => Math.max(thickness, panel.height), 0);

        const place = (desktop, widget, x, y) => {
          const added = desktop.addWidget(widget.name, x, y, widget.width, widget.height);
          if (added instanceof Error)
            throw added;
        };

        for (const desktop of desktops()) {
          if (desktop.screen < 0)
            continue;
          [...desktop.widgets(ident.name), ...desktop.widgets(clock.name)]
            .forEach(widget => widget.remove());
          const screen = screenGeometry(desktop.screen);
          const width = screen.width - panelThickness(desktop.screen, "left")
                                     - panelThickness(desktop.screen, "right");
          place(desktop, ident, margin, margin);
          place(desktop, clock, width - margin - clock.width, margin);
        }
      '';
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
