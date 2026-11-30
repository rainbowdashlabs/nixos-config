/**
  shepard's screen layout for the X11 login screen, matching the Plasma desktop: the left screen,
  the main screen in the middle and the vertical screen on the right, rotated clockwise. SDDM's X11
  greeter does not read Plasma's screen setup, so xrandr applies the layout before it starts.

  All three screens are the same Philips model, and NVIDIA's X11 connector names differ from the
  DRM names Plasma shows, so each screen is found by the vendor, product and serial bytes at the
  start of its EDID. If one of them is missing, the layout is left to the driver.
*/
{ pkgs, ... }:
let
  xrandr = "${pkgs.xrandr}/bin/xrandr";
in
{
  services.xserver.displayManager.setupCommands = ''
    screen_with_edid() {
      ${xrandr} --prop | ${pkgs.gawk}/bin/awk -v id="$1" '
        /^[^ \t]+ connected/ { name = $1 }
        /EDID:/ { getline; gsub(/[ \t]/, ""); if (index($0, id)) print name }
      '
    }
    left=$(screen_with_edid 410c0ec23d240000)
    main=$(screen_with_edid 410c0ec241240000)
    vertical=$(screen_with_edid 410c0ec2d4230000)
    if [ -n "$left" ] && [ -n "$main" ] && [ -n "$vertical" ]; then
      ${xrandr} \
        --output "$left" --mode 2560x1440 --pos 0x554 \
        --output "$main" --mode 2560x1440 --pos 2560x554 --primary \
        --output "$vertical" --mode 2560x1440 --rotate right --pos 5120x0
    fi
  '';
}
