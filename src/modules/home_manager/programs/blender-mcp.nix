/**
  Installs the Blender Lab MCP add-on into Blender's user extensions, enables it, turns on its auto
  start and allows Blender online access, so the bridge for the `blender-mcp` server listens
  whenever Blender runs. The add-on refuses to start its bridge while online access is off.

  Blender keeps enabled add-ons and their settings in `userpref.blend`, which cannot be linked from
  the store, so an activation step installs the package with Blender's own extension command and
  sets the preferences with a script. The package is installed when the installed version differs
  from the packaged one; the preferences are set when the stamp of the last run differs from the
  current add-on and script. Neither runs while Blender is open: a running Blender writes its
  preferences back on quit and would undo the change.
*/
{ config, lib, pkgs, ... }:

let
  source = import ../../../packages/blender-mcp/source.nix { inherit pkgs; };
  addon = import ../../../packages/blender-mcp/addon.nix { inherit pkgs; };
  blender = "/run/current-system/sw/bin/blender";
  blenderVersion = lib.versions.majorMinor pkgs.blender.version;
  manifest = "${config.xdg.configHome}/blender/${blenderVersion}/extensions/user_default/mcp/blender_manifest.toml";
  stampDir = "${config.xdg.stateHome}/blender-mcp";
  setPreferences = pkgs.writeText "blender-mcp-preferences.py" ''
    import bpy

    preferences = bpy.context.preferences
    module = "bl_ext.user_default.mcp"
    if module not in preferences.addons:
        bpy.ops.preferences.addon_enable(module=module)
    preferences.addons[module].preferences.use_autostart = True
    preferences.system.use_online_access = True
    bpy.ops.wm.save_userpref()
  '';
  stamp = "${addon} ${setPreferences}";
in
{
  home.activation.blenderMcpAddon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ${pkgs.gnugrep}/bin/grep -qx 'version = "${source.version}"' ${manifest} 2>/dev/null \
      && [ "$(cat ${stampDir}/stamp 2>/dev/null)" = "${stamp}" ]; then
      :
    elif ${pkgs.procps}/bin/pgrep -u "$USER" -f '/bin/\.?blender(-wrapped)?( |$)' >/dev/null; then
      echo "Blender is running: close it and switch again to set up the MCP add-on ${source.version}."
    else
      if ! ${pkgs.gnugrep}/bin/grep -qx 'version = "${source.version}"' ${manifest} 2>/dev/null; then
        run ${blender} -b -c extension install-file ${addon}/mcp-${source.version}.zip --repo=user_default --enable
      fi
      run ${blender} -b --python ${setPreferences}
      run mkdir -p ${stampDir}
      run sh -c 'echo "${stamp}" > ${stampDir}/stamp'
    fi
  '';
}
