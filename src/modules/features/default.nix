{ ... }:

{
  imports =
    [
      ./bluetooth.nix
      ./audio.nix
      ./docker.nix
      ./virt_manager.nix
      ./security.nix
      ./networking.nix
      ./openlogi.nix
      ./flakes.nix
      ./nix-builds.nix
      ./vpn.nix
      ./cyberdeck.nix
      ./remote-access.nix
    ];

}
