/**
  The Blender Lab MCP release that both the MCP server and the Blender add-on are taken from, so
  the two always speak the same protocol.
*/
{ pkgs }:
rec {
  version = "1.0.3";
  url = "https://projects.blender.org/lab/blender_mcp.git";
  src = pkgs.fetchgit {
    inherit url;
    rev = "refs/tags/v${version}";
    hash = "sha256-pYeByO4Oi5eyynsJhGVd1vBWXHvhGn+Y5LGit6Kazlw=";
  };
}
