/**
  Installs the Blender Lab MCP add-on into Blender's user extensions, enables it and turns on its
  auto start, so the bridge for the `blender-mcp` server listens whenever Blender runs.

  Blender keeps enabled add-ons and their settings in `userpref.blend`, which cannot be linked from
  the store, so an activation step installs the package with Blender's own extension command. It
  runs only when the installed version differs from the packaged one, and not while Blender is open:
  a running Blender writes its preferences back on quit and would undo the change.
*/
{ config, lib, pkgs, ... }:

let
  source = import ../../../packages/blender-mcp/source.nix { inherit pkgs; };
  addon = import ../../../packages/blender-mcp/addon.nix { inherit pkgs; };
  blender = "/run/current-system/sw/bin/blender";
  blenderVersion = lib.versions.majorMinor pkgs.blender.version;
  manifest = "${config.xdg.configHome}/blender/${blenderVersion}/extensions/user_default/mcp/blender_manifest.toml";
  enableAutostart = pkgs.writeText "blender-mcp-autostart.py" ''
    import bpy

    module = "bl_ext.user_default.mcp"
    if module not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module=module)
    bpy.context.preferences.addons[module].preferences.use_autostart = True
    bpy.ops.wm.save_userpref()
  '';
in
{
  home.activation.blenderMcpAddon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ${pkgs.gnugrep}/bin/grep -qx 'version = "${source.version}"' ${manifest} 2>/dev/null; then
      :
    elif ${pkgs.procps}/bin/pgrep -u "$USER" -f '/bin/\.?blender(-wrapped)?( |$)' >/dev/null; then
      echo "Blender is running: close it and switch again to install the MCP add-on ${source.version}."
    else
      run ${blender} -b -c extension install-file ${addon}/mcp-${source.version}.zip --repo=user_default --enable
      run ${blender} -b --python ${enableAutostart}
    fi
  '';
}
