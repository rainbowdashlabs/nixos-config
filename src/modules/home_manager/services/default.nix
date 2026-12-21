{ ... }:

{
  imports = [
    ./flameshot.nix
    # Nextcloud installed via system package instead
    # ./nextcloud.nix
    ./nextcloud-excludes.nix
    ./nextcloud-links.nix
    ./misc.nix
    ./audio.nix
  ];
}
