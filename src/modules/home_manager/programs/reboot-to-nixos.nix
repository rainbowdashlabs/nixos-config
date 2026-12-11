/**
  `reboot-to-nixos <host>`: restarts a dual-boot machine that is running Windows into NixOS, over
  SSH.

  rEFInd boots the system used last, so a machine started remotely can come up in Windows. The
  command logs into Windows' OpenSSH server and sets the firmware's one-time boot target to the
  "Linux Boot Manager" entry (systemd-boot), which skips rEFInd for that one boot and starts NixOS;
  from then on NixOS is the system used last. The entry is found by its name, since `bcdedit`
  labels its fields in the language of the Windows installation.

  The PowerShell script is sent base64-encoded with `-EncodedCommand`, so it reaches Windows
  unchanged whether its SSH shell is cmd or PowerShell. The Windows account has to be an
  administrator, since only an elevated session may change the firmware boot settings.
*/
{ pkgs, ... }:
let
  script = pkgs.writeText "reboot-to-nixos.ps1" ''
    $ErrorActionPreference = 'Stop'
    $blocks = (bcdedit /enum firmware | Out-String) -split '(?:\r?\n){2,}'
    $entry = $blocks | Where-Object { $_ -match 'Linux Boot Manager' } | Select-Object -First 1
    if (-not $entry) { Write-Error 'No "Linux Boot Manager" firmware entry found' }
    $id = [regex]::Match($entry, '\{[0-9a-fA-F-]{36}\}').Value
    bcdedit /set '{fwbootmgr}' bootsequence $id
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Output "Restarting into NixOS ($id)"
    shutdown /r /t 5
  '';
in
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "reboot-to-nixos";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.glibc.bin
        pkgs.openssh
      ];
      text = ''
        if [ $# -ne 1 ]; then
          echo "usage: reboot-to-nixos <windows-ssh-host>" >&2
          exit 2
        fi
        encoded=$(iconv -f UTF-8 -t UTF-16LE ${script} | base64 -w0)
        ssh "$1" powershell -NoProfile -NonInteractive -EncodedCommand "$encoded"
      '';
    })
  ];
}
