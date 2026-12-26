/**
  The Cyberdeck theme for UltraStar Deluxe, in the palette of the Cyberdeck desktop theme. It
  is the bundled Modern theme with its colours replaced by those of `overlay.ini`, merged by
  `theme.py`, so the skin colour chosen in the game's options no longer applies. Its
  one skin, Neon, starts from the textures of Modern's Blue skin and swaps in backgrounds and a
  fallback cover rendered by `generate.py`: neon grid, hex rain, scanlines and the sigil, as on the
  greeter.

  `share/ultrastardx/themes` holds `Cyberdeck.ini` and the skin directory `Cyberdeck`, laid out the
  way UltraStar Deluxe expects in its themes folder.
*/
{ pkgs }:
let
  modern = "${pkgs.ultrastardx}/share/ultrastardx/themes/Modern";
  python = pkgs.python3.withPackages (ps: [ ps.pillow ]);
  cyberdeck = import ../cyberdeck { inherit pkgs; };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "ultrastar-cyberdeck";
  inherit (pkgs.ultrastardx) version;

  dontUnpack = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    themes=$out/share/ultrastardx/themes
    skin=$themes/Cyberdeck
    mkdir -p $skin
    ${python}/bin/python3 -I ${./theme.py} ${modern}.ini ${./overlay.ini} $themes/Cyberdeck.ini
    find ${modern} -maxdepth 1 -type f \( -name '*.png' -o -name '*.jpg' \) -exec cp {} $skin/ \;
    chmod -R u+w $skin

    sed \
      -e 's/^Theme=.*/Theme=Cyberdeck/' \
      -e 's/^Name=.*/Name=Neon\nCreator=Nora/' \
      -e 's/^\([A-Za-z]*BG *= *\)\[bg-main\].*/\1[bg-calm]cyberdeck.jpg/' \
      -e 's/^\(MainBG *= *\).*/\1[bg-main]cyberdeck.jpg/' \
      -e 's/^\(LoadingBG *= *\).*/\1[bg-load]cyberdeck.jpg/' \
      ${modern}/Blue.ini > $skin/Neon.ini

    ${python}/bin/python3 -I ${./generate.py} $skin ${pkgs.hack-font}/share/fonts/truetype/Hack-Regular.ttf ${
      cyberdeck.fonts."Rajdhani-Bold.ttf"
    }

    runHook postInstall
  '';

  meta = {
    description = "Cyberdeck theme for UltraStar Deluxe";
    platforms = pkgs.lib.platforms.all;
  };
}
