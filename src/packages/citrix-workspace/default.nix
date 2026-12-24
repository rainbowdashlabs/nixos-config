/**
  Citrix Workspace from nixpkgs, moved to a newer release than the one nixpkgs pins.

  Citrix only offers its latest release for download, so once nixpkgs falls behind, the version
  it asks for cannot be fetched anymore. The tarball still has to be put into the store by hand:

    nix-prefetch-url file://$PWD/linuxx64-<version>.tar.gz

  From 26.11 on, the tarball bundles OpenCV 5 in `lib/third_party` as `libopencv_*.so.5.0.0`
  only, while the libraries linking against it ask for the `.so.500` soname. The missing soname
  links are created after installing, and the directory is added to the autoPatchelf search path.

  Remove this override once nixpkgs ships this version or a newer one.
*/
{ citrix-workspace, requireFile }:

citrix-workspace.overrideAttrs (finalAttrs: old: {
  version = "26.11.0.103";
  src = requireFile {
    name = "linuxx64-${finalAttrs.version}.tar.gz";
    sha256 = "0glkijmz9qivy11dx192g4g5zxy03wk7f6r9z29b149412mm7n73";
    url = "https://www.citrix.com/downloads/workspace-app/linux/workspace-app-for-linux-latest.html";
  };

  postInstall = (old.postInstall or "") + ''
    for library in "$out"/opt/citrix-icaclient/lib/third_party/libopencv_*.so.5.0.0; do
      ln -s "$(basename "$library")" "''${library%.5.0.0}.500"
    done
  '';

  postFixup = ''
    addAutoPatchelfSearchPath "$out/opt/citrix-icaclient/lib/third_party"
  '' + old.postFixup;
})
