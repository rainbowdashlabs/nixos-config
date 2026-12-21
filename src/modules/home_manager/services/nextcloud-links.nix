/**
  Links folders that live in Nextcloud into the dev tree, so every machine finds them in the same place.
*/
{ config, ... }:

{
  home.file."dev/3d" = {
    force = true;
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Nextcloud/3d";
  };
}
