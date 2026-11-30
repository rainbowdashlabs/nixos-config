/**
  The Cyberdeck look on every host: the SDDM greeter theme, and the look-and-feel package with the
  login splash installed system-wide.

  Qt caches compiled QML by path and modification time. Store files all carry the same time and the
  theme is loaded through the stable /run/current-system path, so the greeter's cache is cleared on
  every activation; otherwise an updated theme would keep showing its old version.
*/
{ pkgs, ... }:
let
  cyberdeck = import ../../packages/cyberdeck { inherit pkgs; };
in
{
  environment.systemPackages = [ cyberdeck ];

  services.displayManager.sddm.theme = "cyberdeck";

  system.activationScripts.cyberdeckGreeterCache = ''
    rm -rf /var/lib/sddm/.cache/*/qmlcache
  '';
}
