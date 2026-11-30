/**
  ksplashqml from plasma-workspace, patched to stay on screen for at least nine seconds after it
  starts. Plasma closes the login splash as soon as the desktop is ready, which on a fast machine is
  barely two seconds after it appears; the patched splash waits out the rest before it exits. Only
  the ksplashqml target is built, so plasma-workspace itself is not rebuilt; without its install step
  the binary still points into the build tree, so its RPATH is trimmed to store paths and takes the
  workspace libraries from the installed plasma-workspace.
*/
{ pkgs }:
pkgs.kdePackages.plasma-workspace.overrideAttrs (old: {
  pname = "ksplashqml-hold";
  patches = (old.patches or [ ]) ++ [ ./minimum-time.patch ];
  outputs = [ "out" ];
  separateDebugInfo = false;
  ninjaFlags = [ "ksplashqml" ];
  installPhase = ''
    runHook preInstall
    install -Dm755 bin/ksplashqml $out/bin/ksplashqml
    patchelf --shrink-rpath --allowed-rpath-prefixes "$NIX_STORE" $out/bin/ksplashqml
    patchelf --add-rpath ${pkgs.kdePackages.plasma-workspace}/lib $out/bin/ksplashqml
    runHook postInstall
  '';
  postInstall = "";
  postFixup = "";
})
