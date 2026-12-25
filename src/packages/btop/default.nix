/**
  btop with the fix from https://github.com/aristocratos/btop/pull/2044 for suspended AMD GPUs.

  A dedicated AMD GPU in runtime suspend answers hwmon reads with EBUSY, so btop never records a
  power percentage for it. The CPU box then reads the last entry of that empty history and crashes
  with a segfault. The patch records 0 % for unreadable power and VRAM values instead.

  Remove this override once btop ships a release containing that pull request.
*/
{ pkgs }:

pkgs.btop.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./btop-pr-2044.patch ];
})
