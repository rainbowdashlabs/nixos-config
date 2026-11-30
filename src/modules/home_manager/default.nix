{ inputs, ... }:

{
  imports =
    [
      inputs.home-manager.nixosModules.home-manager
    ];

  home-manager = {
    useUserPackages = true;
    useGlobalPkgs = true;
    sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];

    users.nora = {
      imports = [
        ./base
        ./programs
        ./services
      ];
    };
  };
}
