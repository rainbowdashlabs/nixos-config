/**
  The Blender Lab MCP add-on as an extension package (`mcp-<version>.zip`), the form
  `blender -c extension install-file` takes.
*/
{ pkgs }:
let
  source = import ./source.nix { inherit pkgs; };
in
pkgs.runCommand "blender-mcp-addon-${source.version}" { nativeBuildInputs = [ pkgs.zip ]; } ''
  mkdir -p $out
  cd ${source.src}/addon/blender_mcp_addon
  zip -X -r $out/mcp-${source.version}.zip .
''
