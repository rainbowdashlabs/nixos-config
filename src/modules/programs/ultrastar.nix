/**
  UltraStar Deluxe and the UltraStar Manager, on the hosts that switch them on. Songs and playlists
  live in Nextcloud and are linked to where UltraStar Deluxe reads them, so every host sings from
  the same library. Neither package ships a desktop entry, so both get one with the icon from their
  own sources.
*/
{
  config,
  lib,
  pkgs,
  ...
}:
let
  library = "/home/nora/Nextcloud/ultrastar";
in
{
  options.programs.ultrastar.enable = lib.mkEnableOption "UltraStar Deluxe with its song library from Nextcloud";

  config = lib.mkIf config.programs.ultrastar.enable {
    environment.systemPackages = [
      pkgs.ultrastardx
      pkgs.ultrastar-manager
    ];

    home-manager.users.nora =
      { config, ... }:
      {
        home.file = lib.genAttrs [ ".ultrastardx/songs" ".ultrastardx/playlists" ] (path: {
          force = true;
          source = config.lib.file.mkOutOfStoreSymlink "${library}/${baseNameOf path}";
        });

        xdg.desktopEntries = {
          ultrastardx = {
            name = "UltraStar Deluxe";
            genericName = "Karaoke Game";
            exec = "ultrastardx";
            icon = "${pkgs.ultrastardx}/share/ultrastardx/resources/icons/ultrastardx-icon.png";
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
