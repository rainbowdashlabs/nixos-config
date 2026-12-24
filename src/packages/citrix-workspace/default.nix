/**
  Citrix Workspace from nixpkgs, moved to a newer release than the one nixpkgs pins.

  Citrix only offers its latest release for download, so once nixpkgs falls behind, the version
  it asks for cannot be fetched anymore. The tarball still has to be put into the store by hand:

    nix-prefetch-url file://$PWD/linuxx64-<version>.tar.gz

  Remove this override once nixpkgs ships this version or a newer one.
*/
{ citrix_workspace, requireFile }:

citrix_workspace.overrideAttrs (finalAttrs: old: {
  version = "26.11.0.103";
  src = requireFile {
    name = "linuxx64-${finalAttrs.version}.tar.gz";
    sha256 = "0glkijmz9qivy11dx192g4g5zxy03wk7f6r9z29b149412mm7n73";
    url = "https://www.citrix.com/downloads/workspace-app/linux/workspace-app-for-linux-latest.html";
  };
})
