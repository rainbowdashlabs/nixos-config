/**
  rEFInd as the first boot menu on every host, in front of systemd-boot and Windows.

  On every boot loader install (each rebuild), with the ESP mounted, the install step brings
  `<ESP>/EFI/refind` into the configured state: the rEFInd binary from nixpkgs, the Cyberdeck theme
  and a generated `refind.conf`. The firmware boot entry for rEFInd is only created when none points
  at it yet, so existing entries and the boot order stay as they are. Creating it is only needed on a
  fresh host, so a failure there prints a warning instead of stopping the switch.

  The menu has fixed entries only and scans nothing, so kernels, initrds, fallback loaders and
  Windows' recovery tools never show up as entries of their own. NixOS starts systemd-boot, which
  lists the generations. Windows is booted from the partition the firmware's first "Windows Boot
  Manager" entry points at, which covers both a Windows boot manager on the same ESP and one on its
  own partition; without such an entry the Windows stanza is left out. An entry's icon is loaded
  from the volume set before it, so the Windows icon line comes before its `volume`.
*/
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cyberdeck = import ../../packages/cyberdeck { inherit pkgs; };
  esp = config.boot.loader.efi.efiSysMountPoint;
  bin = lib.makeBinPath [
    pkgs.coreutils
    pkgs.efibootmgr
    pkgs.gnugrep
    pkgs.util-linux
  ];
  theme = "\\EFI\\refind\\themes\\cyberdeck";
  menu = pkgs.writeText "refind.conf" ''
    timeout 5
    use_nvram false
    resolution max
    scanfor manual
    showtools reboot,shutdown,firmware
    include themes/cyberdeck/theme.conf

    menuentry "NixOS" {
        icon ${theme}\os_nixos.png
        loader \EFI\systemd\systemd-bootx64.efi
    }
  '';
  install = pkgs.writeShellScript "install-refind" ''
    set -eu
    export PATH=${bin}
    target="${esp}/EFI/refind"

    mkdir -p "$target/themes"
    cp --no-preserve=mode ${pkgs.refind}/share/refind/refind_x64.efi "$target/refind_x64.efi"

    rm -rf "$target/themes/cyberdeck"
    cp -r --no-preserve=mode ${cyberdeck}/share/refind/themes/cyberdeck "$target/themes/cyberdeck"

    cp --no-preserve=mode ${menu} "$target/refind.conf"
    windows=$(efibootmgr -v | grep -i "Windows Boot Manager" \
      | grep -oiE 'HD\([0-9]+,GPT,[0-9a-f-]{36}' | head -n1 | cut -d, -f3)
    if [ -n "$windows" ]; then
      cat >> "$target/refind.conf" <<EOF

    menuentry "Windows" {
        icon ${theme}\os_windows.png
        volume $windows
        loader \EFI\Microsoft\Boot\bootmgfw.efi
    }
    EOF
    else
      echo "rEFInd: no Windows Boot Manager entry found, leaving Windows out of the menu"
    fi

    rm -rf "$target/next-theme" "${esp}/refind_linux.conf"

    ${lib.optionalString config.boot.loader.efi.canTouchEfiVariables ''
      if ! efibootmgr | grep -qi "rEFInd"; then
        partition=$(findmnt -no SOURCE "${esp}" | head -n1)
        disk="/dev/$(lsblk -no PKNAME "$partition" || true)"
        number=$(cat "/sys/class/block/$(basename "$partition")/partition" || true)
        efibootmgr --create --disk "$disk" --part "$number" \
          --loader '\EFI\refind\refind_x64.efi' --label "rEFInd Boot Manager" \
          || echo "rEFInd: could not create the firmware boot entry, add it by hand" >&2
      fi
    ''}
  '';
in
lib.mkIf config.boot.loader.systemd-boot.enable {
  boot.loader.systemd-boot.extraInstallCommands = "${install}";
}
