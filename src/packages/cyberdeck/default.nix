/**
  The Cyberdeck theme: a cyberpunk look in yellow, cyan, magenta and dark red for boot, login,
  splash, lock screen and desktop. Bundles Orbitron and Rajdhani (OFL) from google/fonts and the
  original sigil and wordmark.

  `share/cyberdeck/shared` holds the QML components the greeter, splash and lock screen are built
  from, `share/cyberdeck/assets` the SVG artwork.
  `share/sddm/themes/cyberdeck` is the greeter, with its own copy of the components.
  `share/plasma/look-and-feel/dev.chojo.cyberdeck` holds the login splash, again with its own copy.
  `share/plasma/shells/dev.chojo.cyberdeck` is a shell package that only carries the lock screen;
  kscreenlocker takes its lock screen from the shell named in `PLASMA_DEFAULT_SHELL`.
  `share/color-schemes/Cyberdeck.colors` and `share/konsole/Cyberdeck.colorscheme` are the colour
  schemes for Qt/KDE apps and Konsole.
  `share/plymouth/themes/cyberdeck` is the boot splash, a Plymouth script theme with its artwork
  rendered from SVG at build time.
  The licence covers the bundled fonts.
*/
{ pkgs }:
let
  fontsCommit = "5026800714d07231937d92eb4cceabf06e05d74e";
  googleFont =
    path: name: hash:
    pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/google/fonts/${fontsCommit}/ofl/${path}";
      inherit name hash;
    };
  fonts = {
    "Orbitron.ttf" =
      googleFont "orbitron/Orbitron%5Bwght%5D.ttf" "Orbitron.ttf"
        "sha256-9C2y3RbmQiWONXgpFuzrHc2+oG+5WNd61x3FljWH6P0=";
    "Rajdhani-Regular.ttf" =
      googleFont "rajdhani/Rajdhani-Regular.ttf" "Rajdhani-Regular.ttf"
        "sha256-bh/CKKgxglGm5WlQLsV7rB5GVsWC+S9ZzOzEaI4Dm5g=";
    "Rajdhani-Medium.ttf" =
      googleFont "rajdhani/Rajdhani-Medium.ttf" "Rajdhani-Medium.ttf"
        "sha256-Ev99z+TCBuOHWsU7F2LqtX3movp/WobCa5e4jWWR6sI=";
    "Rajdhani-SemiBold.ttf" =
      googleFont "rajdhani/Rajdhani-SemiBold.ttf" "Rajdhani-SemiBold.ttf"
        "sha256-lLvSWhjKZlmZ/rBaU33p/SuGDc+3i76coAJwglvyNdo=";
    "Rajdhani-Bold.ttf" =
      googleFont "rajdhani/Rajdhani-Bold.ttf" "Rajdhani-Bold.ttf"
        "sha256-aRRw3TKGoU6Wd5QNC/dXlheYQbpSFcvaGiyJEKMiav0=";
  };
  licences = {
    "OFL-Orbitron.txt" =
      googleFont "orbitron/OFL.txt" "OFL-Orbitron.txt"
        "sha256-q2CbDhENYiQ1/zN83yMyiFVuARu/m9BVC+mIRsBjCBk=";
    "OFL-Rajdhani.txt" =
      googleFont "rajdhani/OFL.txt" "OFL-Rajdhani.txt"
        "sha256-9i7zV9Ohw9J+3TWm4bo1DoqNE0mXl5ZO6t778LOxXR8=";
  };
  fontDir = pkgs.linkFarm "cyberdeck-fonts" (
    pkgs.lib.mapAttrsToList (name: path: { inherit name path; }) fonts
  );
  installAll =
    files: dir:
    pkgs.lib.concatStringsSep "\n" (
      pkgs.lib.mapAttrsToList (name: src: "install -Dm644 ${src} ${dir}/${name}") files
    );
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "cyberdeck";
  version = "1.0.0";

  src = ./.;

  nativeBuildInputs = [ pkgs.librsvg ];

  FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ fontDir ]; };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    ${installAll fonts "$out/share/fonts/truetype/cyberdeck"}
    ${installAll licences "$out/share/licenses/cyberdeck"}

    mkdir -p $out/share/cyberdeck
    cp -r shared assets $out/share/cyberdeck/
    ln -s $out/share/fonts/truetype/cyberdeck $out/share/cyberdeck/shared/fonts

    install -d $out/share/sddm/themes/cyberdeck
    cp sddm/* $out/share/sddm/themes/cyberdeck/
    cp -rL $out/share/cyberdeck/shared $out/share/sddm/themes/cyberdeck/components

    lnf=$out/share/plasma/look-and-feel/dev.chojo.cyberdeck
    install -d $lnf
    cp -r lookandfeel/* $lnf/
    cp -rL $out/share/cyberdeck/shared $lnf/contents/components

    lock=$out/share/plasma/shells/dev.chojo.cyberdeck
    install -d $lock
    cp -r lockscreen/* $lock/
    cp -rL $out/share/cyberdeck/shared $lock/contents/components

    install -Dm644 colors/Cyberdeck.colors $out/share/color-schemes/Cyberdeck.colors
    install -Dm644 colors/Cyberdeck.colorscheme $out/share/konsole/Cyberdeck.colorscheme

    export XDG_CACHE_HOME=$TMPDIR
    theme=$out/share/plymouth/themes/cyberdeck
    install -d $theme
    substitute plymouth/cyberdeck.plymouth $theme/cyberdeck.plymouth --replace-fail @themeDir@ $theme
    cp plymouth/cyberdeck.script $theme/
    fill() {
      sed -e "s|@fill@|$2|" -e "s|@text@|''${3:-}|" "plymouth/$1.svg.in" > "$TMPDIR/$1.svg"
      rsvg-convert "$TMPDIR/$1.svg" -o "$4"
    }
    rsvg-convert -w 160 -h 160 assets/sigil.svg -o $theme/sigil.png
    rsvg-convert plymouth/rule.svg -o $theme/rule.png
    fill wordmark "#fcee0a" "" $theme/wordmark.png
    fill wordmark "#00f0ff" "" $theme/wordmark-cyan.png
    fill wordmark "#ff2a6d" "" $theme/wordmark-magenta.png
    fill label "#00f0ff" "BOOT SEQUENCE // INITIALIZING" $theme/label-boot.png
    fill label "#ff2a6d" "SYSTEMS ONLINE" $theme/label-online.png
    fill label "#ff2a6d" "SHUTTING DOWN // LINK SEVERED" $theme/label-shutdown.png
    fill segment "#fcee0a" "" $theme/segment-on.png
    fill segment "#23230f" "" $theme/segment-off.png
    fill segment "#ff2a6d" "" $theme/segment-full.png

    runHook postInstall
  '';

  passthru = { inherit fonts; };

  meta = {
    description = "Cyberpunk theme for boot, login, lock screen and Plasma";
    license = pkgs.lib.licenses.ofl;
    platforms = pkgs.lib.platforms.linux;
  };
}
