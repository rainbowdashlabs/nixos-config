/**
  Lets the JetBrains IDEs stop quickly at logout and shutdown. Plasma starts each IDE in a transient
  `app-<desktop id>@<uuid>.service`, and the IDE spawns its `jetbrainsd` daemon into that unit.
  `jetbrainsd` ignores SIGTERM, so the unit sat in its stop job for the default 90 seconds before
  systemd killed it. A template drop-in reaches those transient instances and cuts the wait to five
  seconds, after which the daemon is killed.
*/
{ lib, ... }:

let
  desktopIds = [
    "intellij\\x2didea"
    "pycharm"
    "datagrip"
    "webstorm"
  ];
  quickStop = {
    overrideStrategy = "asDropin";
    text = ''
      [Service]
      TimeoutStopSec=5s
    '';
  };
in
{
  systemd.user.units = lib.genAttrs (map (id: "app-${id}@.service") desktopIds) (_: quickStop);
}
