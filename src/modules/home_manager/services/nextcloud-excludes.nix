/**
  User exclude list of the Nextcloud desktop client: keeps Blender backups, build tool caches and dependency
  folders out of the sync. The client reads this list on top of its built-in system list, so only the additions
  belong here. Folders such as build/, target/ or dist/ stay synced, because the same names also hold real content.
*/
{ ... }:

{
  xdg.configFile."Nextcloud/sync-exclude.lst" = {
    force = true;
    text = ''
      *.blend1
      __pycache__/
      *.pyc
      .venv/
      .mypy_cache/
      .pytest_cache/
      .ruff_cache/
      .tox/
      .gradle/
      .kotlin/
      node_modules/
      .direnv/
    '';
  };
}
