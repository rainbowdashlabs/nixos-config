/**
  The Blender Lab MCP server, pinned to a release tag and started through uvx on the Python of
  nixpkgs.

  It is not built with buildPythonApplication because it requires mcp below 2, while nixpkgs only
  carries mcp 2. uvx resolves its dependencies from PyPI on the first start and caches them.
*/
{ pkgs }:
let
  version = "v1.0.3";
in
pkgs.writeShellApplication {
  name = "blender-mcp";
  runtimeInputs = [ pkgs.uv ];
  text = ''
    export UV_PYTHON_DOWNLOADS=never
    exec uvx --python ${pkgs.python3}/bin/python3 \
      --from "git+https://projects.blender.org/lab/blender_mcp.git@${version}#subdirectory=mcp" \
      blender-mcp "$@"
  '';
}
