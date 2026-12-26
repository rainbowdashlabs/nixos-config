/**
  UltraStar Deluxe and the UltraStar Manager, on the hosts that switch them on. Songs, playlists
  and themes live in Nextcloud and are linked to where UltraStar Deluxe reads them, so every host
  sings from the same library in the same looks. The Cyberdeck theme is installed into the game's
  own themes folder next to the bundled ones, because the user's themes folder is the Nextcloud
  one; the game reads both. Neither package ships a desktop entry, so both get one with the icon
  from their own sources.
*/
{
  config,
  lib,
  pkgs,
  ...
}:
let
  library = "/home/nora/Nextcloud/ultrastar";
  cyberdeckTheme = import ../../packages/ultrastar-cyberdeck { inherit pkgs; };
  ultrastardx = pkgs.ultrastardx.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      cp -r ${cyberdeckTheme}/share/ultrastardx/themes/. $out/share/ultrastardx/themes/
    '';
  });
in
{
  options.programs.ultrastar.enable = lib.mkEnableOption "UltraStar Deluxe with its song library from Nextcloud";

  config = lib.mkIf config.programs.ultrastar.enable {
    environment.systemPackages = [
      ultrastardx
      pkgs.ultrastar-manager
    ];

    home-manager.users.nora =
      { config, ... }:
      {
        home.file =
          lib.genAttrs [ ".ultrastardx/songs" ".ultrastardx/playlists" ".ultrastardx/themes" ]
            (path: {
              force = true;
              source = config.lib.file.mkOutOfStoreSymlink "${library}/${baseNameOf path}";
            });

        xdg.desktopEntries = {
          ultrastardx = {
            name = "UltraStar Deluxe";
            genericName = "Karaoke Game";
            exec = "ultrastardx";
            icon = "${ultrastardx}/share/ultrastardx/resources/icons/ultrastardx-icon.png";
            categories = [
              "Game"
              "AudioVideo"
            ];
          };
          ultrastar-manager = {
            name = "UltraStar Manager";
            genericName = "Karaoke Song Manager";
            exec = "UltraStar-Manager";
            icon = "${pkgs.ultrastar-manager.src}/src/resources/UltraStar-Manager96.png";
            categories = [
              "AudioVideo"
              "Utility"
            ];
          };
        };
      };
  };
}
