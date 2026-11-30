/**
  candy-icons recoloured to the Cyberdeck palette at build time (see `recolor.py`), installed under
  its own name, `candy-icons-cyberdeck`, so a copy of the original theme in the user's data
  directory cannot shadow it. Links that point outside the theme (to /usr/share) are dropped, so
  those icons fall back to the inherited themes.
*/
{ pkgs }:
pkgs.stdenvNoCC.mkDerivation {
  pname = "candy-icons-cyberdeck";
  inherit (pkgs.candy-icons) version;

  src = pkgs.candy-icons;

  nativeBuildInputs = [ pkgs.python3 ];

  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    theme=$out/share/icons/candy-icons-cyberdeck
    mkdir -p $out/share/icons
    cp -r share/icons/candy-icons $theme
    chmod -R u+w $theme
    sed -i -e 's/^Name=.*/Name=candy-icons-cyberdeck/' -e 's/^Comment=.*/Comment=candy-icons in the Cyberdeck palette/' $theme/index.theme
    python3 ${./recolor.py} $theme
    find $theme -xtype l -delete

    runHook postInstall
  '';

  meta = pkgs.candy-icons.meta // {
    description = "candy-icons recoloured to the Cyberdeck palette";
  };
}
