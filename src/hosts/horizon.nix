{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hosts.hardware scan.
      ./hardware/horizon.nix
      ./../modules
    ];

  networking.hostName = "horizon";

  hardware.amdgpu.initrd.enable = true;

  system.stateVersion = "23.11";
}
