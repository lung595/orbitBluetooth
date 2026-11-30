#!/usr/bin/env python3
"""Orbit uninstall sweep: erases what the shell keeps for Orbit once it is
uninstalled, so that removing the plugin leaves nothing (value 12, D259).

DMS deletes the plugin folder but keeps everything it stored for it: the
entry in plugin_settings.json, the widgets in every bar, the Control Center
tile, the desktop widgets and their positions. So when Orbit is unloaded and
its plugin.json is gone, components/common/UninstallSweep.qml starts this script.
The plugin folder no longer exists by then, so the script is passed from
memory with "python3 -c" and depends on nothing in it:

    python3 -c <this file> <plugin id> <plugin.json> <cache dir>
            <settings.json> <plugin_settings.json> <session.json>

DMS's plugin state file for Orbit (<state>/plugins/<id>_state.json, beside
session.json: the first-use tips already seen) goes too.
The link the loopbacks read their config through
($XDG_RUNTIME_DIR/orbit-loopback.conf -> /dev/fd/3, no data) goes too.
It waits a few seconds and checks again, because an update may delete the
folder and clone it back: nothing is erased if plugin.json came back.
If the volume keys are bound to Orbit (at its first start, NAK-214,
or on the user's click, D265), they are set back to DMS's own action
with DMS's own command (`dms keybinds set`), only those whose action
is still Orbit's. Not `dms keybinds reset`: DMS's binds.kdl is itself the
default, so a reset would leave the key unbound.
The shell watches these three files and reloads them when they change, so
editing them here is the same as a user editing them by hand. Each file is
written atomically and only if something of Orbit's was found in it.
Nothing is printed and nothing is sent anywhere.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

# Long enough for an update to clone the folder back
GRACE_SECONDS = 4

SIDES = ("leftWidgets", "centerWidgets", "rightWidgets")


def mine(plugin_id, value):
    """True for this plugin's widget ids: "<id>", "<id>:<variant>" and the
    Control Center's "plugin_<id>"."""
    text = str(value)
    return any(text == p or text.startswith(p + ":") for p in (plugin_id, "plugin_" + plugin_id))


def widget_id(widget):
    return widget.get("id") if isinstance(widget, dict) else widget


def drop_plugin_settings(plugin_id, data):
    if not isinstance(data, dict) or plugin_id not in data:
        return False
    del data[plugin_id]
    return True


def drop_widgets(plugin_id, data):
    """Removes the plugin from the bars, the Control Center and the desktop.
    Returns (changed, ids of the removed desktop widgets)."""
    if not isinstance(data, dict):
        return False, []
    changed = False
    for bar in data.get("barConfigs") or []:
        if not isinstance(bar, dict):
            continue
        for side in SIDES:
            items = bar.get(side)
            if not isinstance(items, list):
                continue
            kept = [w for w in items if not mine(plugin_id, widget_id(w))]
            if len(kept) != len(items):
                bar[side] = kept
                changed = True
    tiles = data.get("controlCenterWidgets")
    if isinstance(tiles, list):
        kept = [w for w in tiles if not mine(plugin_id, widget_id(w))]
        if len(kept) != len(tiles):
            data["controlCenterWidgets"] = kept
            changed = True
    removed = []
    desktop = data.get("desktopWidgetInstances")
    if isinstance(desktop, list):
        kept = []
        for inst in desktop:
            if isinstance(inst, dict) and mine(plugin_id, inst.get("widgetType")):
                removed.append(inst.get("id"))
            else:
                kept.append(inst)
        if removed:
            data["desktopWidgetInstances"] = kept
            changed = True
    return changed, removed


def drop_positions(instance_ids, data):
    positions = data.get("desktopWidgetInstancePositions") if isinstance(data, dict) else None
    if not isinstance(positions, dict):
        return False
    found = [i for i in instance_ids if i in positions]
    for i in found:
        del positions[i]
    return bool(found)


def edit(path, change):
    """Loads a JSON file, applies change(data) -> bool and, when it returns
    True, writes it back atomically with the same permissions. A missing or
    unreadable file is left alone. What it returns says what was written:
    a file that could not be written gives the unchanged answer, so that
    what depends on it (the desktop widgets' positions) is kept too."""
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return None
    result = change(data)
    if not (result[0] if isinstance(result, tuple) else result):
        return result
    failed = (False, []) if isinstance(result, tuple) else False
    # A settings file kept as a link (stow, home-manager...) stays a link:
    # the new content goes to the file it points to, not over the link
    path = os.path.realpath(path)
    # A file that cannot be written there (a link into home-manager's
    # read-only /nix/store) is left as it is: the rest of the clean-up, the
    # volume keys above all, must still run
    try:
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".orbit-")
    except OSError:
        return failed
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            # Same layout as the shell's JSON.stringify(data, null, 2)
            json.dump(data, f, indent=2, ensure_ascii=False)
        shutil.copymode(path, tmp)
        os.replace(tmp, path)
    except OSError:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        return failed
    return result


VOLUME_KEYS = {"XF86AudioRaiseVolume": "increment", "XF86AudioLowerVolume": "decrement"}
# DMS's step, kept at the end of Orbit's action as its fallback. Same
# format as components/volume/Keys.js (Python cannot load it): change both together.
FALLBACK_STEP = 3


def run_dms(args):
    """Runs a dms command (argument list, no shell); its output, or None."""
    try:
        done = subprocess.run(["dms"] + args, capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.SubprocessError):
        return None
    return done.stdout if done.returncode == 0 else None


def orbit_keys(plugin_id, listing):
    """The volume keys whose action calls this plugin, from
    `dms keybinds show niri`, each with the DMS step it goes back to."""
    try:
        data = json.loads(listing or "")
    except ValueError:
        return {}
    groups = data.get("binds") if isinstance(data, dict) else None
    if not isinstance(groups, dict):
        return {}
    mark = "ipc call " + plugin_id + " volume"
    found = {}
    for binds in groups.values():
        for bind in binds if isinstance(binds, list) else []:
            if not isinstance(bind, dict):
                continue
            key, action = bind.get("key"), bind.get("action")
            if key in VOLUME_KEYS and isinstance(action, str) and mark in action and key not in found:
                m = re.search(r"(?:increment|decrement)\W+(\d{1,2})\W*$", action)
                found[key] = min(20, max(1, int(m.group(1)))) if m else FALLBACK_STEP
    return found


def give_back_keys(plugin_id, run=run_dms):
    """Sets the volume keys still bound to this plugin back to DMS's own
    action, as DMS writes it."""
    keys = orbit_keys(plugin_id, run(["keybinds", "show", "niri"]))
    for key, step in keys.items():
        run(["keybinds", "set", "niri", key, "spawn dms ipc call audio %s %d" % (VOLUME_KEYS[key], step), "--allow-when-locked", "--json"])
    return list(keys)


def valid(plugin_id, manifest, cache, files):
    if not re.fullmatch(r"[A-Za-z0-9_-]{1,64}", plugin_id):
        return False
    if os.path.basename(manifest) != "plugin.json":
        return False
    # Only ever deletes a folder named after the plugin
    if os.path.basename(cache.rstrip("/")) != plugin_id:
        return False
    return all(os.path.isabs(p) for p in [manifest, cache] + files)


# The link every loopback of Orbit reads its config through (Route.js,
# LOOPBACK_SCRIPT): it holds no data and goes at logout (tmpfs), but
# "uninstalling leaves nothing" holds only if it goes now too
LOOPBACK_LINK = "orbit-loopback.conf"
LOOPBACK_TARGET = "/dev/fd/3"


def forget_loopback_link(runtime):
    """Removes Orbit's loopback config link from the runtime folder, only if
    it is that exact link: a file or another link of that name stays."""
    if not runtime or not os.path.isabs(runtime):
        return
    path = os.path.join(runtime, LOOPBACK_LINK)
    try:
        if os.path.islink(path) and os.readlink(path) == LOOPBACK_TARGET:
            os.unlink(path)
    except OSError:
        pass


def forget_state(plugin_id, session):
    """Removes DMS's state file of the plugin (savePluginState), which sits
    in the plugins folder beside session.json. Only that exact file name."""
    path = os.path.join(os.path.dirname(session), "plugins", plugin_id + "_state.json")
    try:
        if os.path.isfile(path) and not os.path.islink(path):
            os.remove(path)
    except OSError:
        pass


def sweep(plugin_id, manifest, cache, settings, plugin_settings, session, grace=GRACE_SECONDS, run=run_dms, runtime=None):
    """Returns True when the plugin was found uninstalled and swept.
    `runtime` is $XDG_RUNTIME_DIR unless given (the tests give their own)."""
    if not valid(plugin_id, manifest, cache, [settings, plugin_settings, session]):
        return False
    time.sleep(grace)
    if os.path.exists(manifest):
        return False
    shutil.rmtree(cache, ignore_errors=True)
    forget_loopback_link(os.environ.get("XDG_RUNTIME_DIR") if runtime is None else runtime)
    forget_state(plugin_id, session)
    edit(plugin_settings, lambda d: drop_plugin_settings(plugin_id, d))
    result = edit(settings, lambda d: drop_widgets(plugin_id, d))
    removed = result[1] if isinstance(result, tuple) else []
    if removed:
        edit(session, lambda d: drop_positions(removed, d))
    give_back_keys(plugin_id, run)
    return True


if __name__ == "__main__":
    if len(sys.argv) == 7:
        sweep(*sys.argv[1:7])
