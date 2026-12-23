/**
  The Blender Lab MCP server, pinned to the release in `source.nix` and started through uvx on the
  Python of nixpkgs.

  It is not built with buildPythonApplication because it requires mcp below 2, while nixpkgs only
  carries mcp 2. uvx resolves its dependencies from PyPI on the first start and caches them. It
  installs from the git tag rather than the store copy, because setuptools writes its egg-info into
  the source tree, which the store keeps read-only.
*/
{ pkgs }:
let
  source = import ./source.nix { inherit pkgs; };
in
pkgs.writeShellApplication {
  name = "blender-mcp";
  runtimeInputs = [ pkgs.uv ];
  text = ''
    export UV_PYTHON_DOWNLOADS=never
    exec uvx --python ${pkgs.python3}/bin/python3 \
      --from "git+${source.url}@v${source.version}#subdirectory=mcp" \
      blender-mcp "$@"
  '';
}
