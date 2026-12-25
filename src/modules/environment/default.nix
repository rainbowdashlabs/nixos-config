{ config, lib, pkgs, inputs, ... }:

let
  unstablePkgs = import inputs.nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };

  cudaPkgs = import inputs.nixpkgs {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = {
      allowUnfree = true;
      cudaSupport = true;
    };
  };

  hasNvidia = lib.elem "nvidia" config.services.xserver.videoDrivers;
  blenderForGpu = if hasNvidia then cudaPkgs.blender else pkgs.blender;

in
{
  imports = [ ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  environment = {

    # Some wayland enforcer shit
    sessionVariables = {
      NIXOS_OZONE_WL = "1";
      SDL_VIDEODRIVER = "wayland";
    };

    systemPackages =
      (with pkgs; [
        # basics
        fastfetch
        kdePackages.yakuake # terminal
        kdePackages.kcalc
        (import ../../packages/btop { inherit pkgs; })
        # cli tools
        bash
        less
        bat
        tldr
        wget
        wl-clipboard
        # development
        gnumake
        typora
        docker-compose
        libgcc
        wireguard-tools
        pipenv
        uv
        poetry
        git-lfs
        lazygit
        gh
        jq
        unzip
        streamcontroller
        # communication
        thunderbird
        discord-ptb
        element-desktop
        slack
        signal-desktop
        # media
        spotify
        pear-desktop
        flameshot
        mpv
        vlc
        blenderForGpu
        (import ../../packages/blender-mcp { inherit pkgs; })
        #libreoffice
        onlyoffice-desktopeditors
        nextcloud-client
        # games
        prismlauncher
        lutris
        (retroarch.withCores (cores: with cores; [ desmume melondsds ]))
        # steam # installed via programs.steam (see modules/programs/steam.nix)
        protonup-qt
        # tooling
        clinfo
        vulkan-tools
        gpu-viewer
        pciutils
        coreutils-full
        gparted
        # bootloading
        efibootmgr
        # java
        (gradle.overrideAttrs {
          javaToolchains = with pkgs; [ jdk11 jdk17 jdk21 ];
        })
        (chromium.override {
          enableWideVine = true;
          commandLineArgs = [
            "--enable-features=AcceleratedVideoEncoder,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks,Vulkan,DefaultANGLEVulkan,VulkanFromANGLE"
            "--enable-features=VaapiIgnoreDriverChecks,VaapiVideoDecoder,PlatformHEVCDecoderSupport"
            "--enable-features=UseMultiPlaneFormatForHardwareVideo"
            "--enable-features=AcceleratedVideoEncoder"
            "--ignore-gpu-blocklist"
            "--enable-zero-copy"
          ];
        }) # enables drm protected content
        (anydesk.overrideAttrs (old: {
          src = fetchurl {
            inherit (old.src) urls;
            hash = "sha256-zS5P2eyTHZY7cBW8mQ2Q6M0lXcx9VZZTtpG3Bb6u7IQ=";
          };
        }))
      ]) ++
      (with unstablePkgs; [
        intellij-idea
        datagrip
        webstorm
        pycharm
        discord
        claude-code
        # emulation
        ##wineWowPackages.stable
        #winetricks
        #wineWowPackages.waylandFull
        #corefonts
      ]);
    pathsToLink = [ "/share/zsh" ];


  };

  services.udev.packages = [ pkgs.streamcontroller ];
  # Additional setting for android studio
  #androidenv.accept_license = true;
}
