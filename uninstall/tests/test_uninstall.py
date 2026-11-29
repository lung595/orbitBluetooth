"""Tests for the uninstall cleanup: what it removes once the plugin folder is gone, and what it keeps."""

import json
import os
import tempfile
import unittest

import orbit_uninstall as U

ID = "orbitBluetooth"
# What the ghost group learned (D299): hashed members, a use count and a day
HABIT_TAGS = "1a2b3c4d,9f8e7d6c"
# A device the new-device offer remembers (Offers.js)
OFFER_TAG = "5e6f7a8b"


def write(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)


def read(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


class Shell:
    """A fake shell configuration with Orbit and a neighbour everywhere."""

    def __init__(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = self.tmp.name
        self.plugin = os.path.join(root, "plugins", ID)
        os.makedirs(self.plugin)
        self.manifest = os.path.join(self.plugin, "plugin.json")
        write(self.manifest, {"id": ID})
        self.cache = os.path.join(root, "cache", ID)
        os.makedirs(os.path.join(self.cache, "pictures"))
        # The battery history lives in the cache folder, so the sweep takes it too
        os.makedirs(os.path.join(self.cache, "battery"))
        write(os.path.join(self.cache, "battery", "history.json"), {"v": 1})
        self.settings = os.path.join(root, "settings.json")
        self.plugin_settings = os.path.join(root, "plugin_settings.json")
        self.session = os.path.join(root, "session.json")
        write(self.plugin_settings, {
            ID: {"enabled": True, "pcLevels": {}, "learnHabits": True,
                 "togetherHabits": {HABIT_TAGS: {"n": 3, "d": 20000}},
                 "offerMemory": {OFFER_TAG: {"t": 20000, "s": 3, "i": 1, "u": 20007}}},
            "abyss": {"enabled": True},
        })
        write(self.settings, {
            "barConfigs": [
                {"id": "default", "leftWidgets": ["clock"], "centerWidgets": [],
                 "rightWidgets": [{"id": "battery"}, {"id": ID, "enabled": True}]},
                {"id": "second", "rightWidgets": [ID + ":compact", "orbitBluetoothFake"]},
            ],
            "controlCenterWidgets": [{"id": "volume"}, {"id": "plugin_" + ID}],
            "desktopWidgetInstances": [
                {"id": "dw_1", "widgetType": ID},
                {"id": "dw_2", "widgetType": "modernClock"},
            ],
            "theme": "dark",
        })
        write(self.session, {"desktopWidgetInstancePositions": {"dw_1": {"x": 1}, "dw_2": {"x": 2}}, "other": 1})

        # A made-up $XDG_RUNTIME_DIR, with the loopbacks' config link in it
        self.runtime = os.path.join(root, "run")
        os.makedirs(self.runtime)
        self.link = os.path.join(self.runtime, "orbit-loopback.conf")
        os.symlink("/dev/fd/3", self.link)
        # dms commands asked for, answered from a made-up keybind listing
        self.calls = []
        self.listing = {"binds": {"Audio": [
            {"key": "XF86AudioRaiseVolume", "action": 'spawn sh -c "case ... dms ipc call orbitBluetooth volume ... esac orbit up increment 5"'},
            {"key": "XF86AudioLowerVolume", "action": "spawn dms ipc call audio decrement 3"},
            {"key": "Mod+V", "action": "spawn dms ipc call orbitBluetooth volume up"},
        ]}}

    def dms(self, args):
        self.calls.append(args)
        return json.dumps(self.listing) if args[:2] == ["keybinds", "show"] else '{"success": true}'

    def run(self):
        return U.sweep(ID, self.manifest, self.cache, self.settings, self.plugin_settings, self.session, grace=0, run=self.dms, runtime=self.runtime)


class SweepTest(unittest.TestCase):
    def setUp(self):
        self.shell = Shell()
        self.addCleanup(self.shell.tmp.cleanup)

    def test_nothing_happens_while_the_plugin_is_installed(self):
        # Also an update that re-clones during the grace period: plugin.json exists again when checked
        # Counter-proof of test_uninstalled_plugin_forgets_what_it_learned: only the missing plugin.json erases the memory
        before = [read(p) for p in (self.shell.settings, self.shell.plugin_settings, self.shell.session)]
        self.assertFalse(self.shell.run())
        after = [read(p) for p in (self.shell.settings, self.shell.plugin_settings, self.shell.session)]
        self.assertEqual(before, after)
        self.assertTrue(os.path.isdir(self.shell.cache))

    def test_uninstalled_plugin_leaves_nothing(self):
        os.remove(self.shell.manifest)
        self.assertTrue(self.shell.run())
        self.assertFalse(os.path.exists(self.shell.cache))
        self.assertEqual(read(self.shell.plugin_settings), {"abyss": {"enabled": True}})
        s = read(self.shell.settings)
        self.assertEqual(s["barConfigs"][0]["rightWidgets"], [{"id": "battery"}])
        self.assertEqual(s["barConfigs"][0]["leftWidgets"], ["clock"])
        # A look-alike id is not Orbit's
        self.assertEqual(s["barConfigs"][1]["rightWidgets"], ["orbitBluetoothFake"])
        self.assertEqual(s["controlCenterWidgets"], [{"id": "volume"}])
        self.assertEqual(s["desktopWidgetInstances"], [{"id": "dw_2", "widgetType": "modernClock"}])
        self.assertEqual(s["theme"], "dark")
        self.assertEqual(read(self.shell.session), {"desktopWidgetInstancePositions": {"dw_2": {"x": 2}}, "other": 1})

    def test_uninstalled_plugin_forgets_what_it_learned(self):
        os.remove(self.shell.manifest)
        self.shell.run()
        for path in (self.shell.settings, self.shell.plugin_settings, self.shell.session):
            with open(path, encoding="utf-8") as f:
                text = f.read()
            self.assertNotIn(HABIT_TAGS, text)
            self.assertNotIn("togetherHabits", text)
            self.assertNotIn(OFFER_TAG, text)
            self.assertNotIn("offerMemory", text)

    def test_untouched_files_are_not_rewritten(self):
        os.remove(self.shell.manifest)
        write(self.shell.session, {"other": 1})
        stamp = os.stat(self.shell.session).st_mtime_ns
        write(self.shell.settings, {"theme": "dark"})
        self.shell.run()
        self.assertEqual(os.stat(self.shell.session).st_mtime_ns, stamp)

    def test_permissions_are_kept(self):
        os.remove(self.shell.manifest)
        os.chmod(self.shell.plugin_settings, 0o600)
        self.shell.run()
        self.assertEqual(os.stat(self.shell.plugin_settings).st_mode & 0o777, 0o600)

    def test_a_linked_settings_file_stays_a_link(self):
        # dotfiles kept elsewhere and linked in (stow, home-manager)
        os.remove(self.shell.manifest)
        real = os.path.join(self.shell.tmp.name, "dotfiles-settings.json")
        os.replace(self.shell.settings, real)
        os.symlink(real, self.shell.settings)
        self.shell.run()
        self.assertTrue(os.path.islink(self.shell.settings))
        self.assertEqual(read(real)["controlCenterWidgets"], [{"id": "volume"}])

    def test_a_link_into_a_read_only_folder_is_left_and_the_sweep_goes_on(self):
        # home-manager links a file into /nix/store, which nobody can write.
        # The plugin's settings are the first file edited: everything after
        # them must still run, the volume keys above all.
        os.remove(self.shell.manifest)
        store = os.path.join(self.shell.tmp.name, "store")
        os.mkdir(store)
        real = os.path.join(store, "hm-plugin_settings.json")
        os.replace(self.shell.plugin_settings, real)
        os.symlink(real, self.shell.plugin_settings)
        self.read_only(store)
        before = read(real)
        self.assertTrue(self.shell.run())
        self.assertTrue(os.path.islink(self.shell.plugin_settings))
        self.assertEqual(read(real), before)
        self.assertEqual(read(self.shell.settings)["controlCenterWidgets"], [{"id": "volume"}])
        self.assertEqual(len([c for c in self.shell.calls if c[1] == "set"]), 1)

    def read_only(self, folder):
        os.chmod(folder, 0o555)
        self.addCleanup(os.chmod, folder, 0o755)
        # Root writes through folder permissions: nothing to test then
        if os.access(folder, os.W_OK):
            self.skipTest("the folder can still be written (root)")

    def test_widgets_left_in_a_read_only_file_keep_their_positions(self):
        # settings.json itself in the store: its desktop widgets stay, so
        # their positions in the session file must stay with them
        os.remove(self.shell.manifest)
        store = os.path.join(self.shell.tmp.name, "store")
        os.mkdir(store)
        real = os.path.join(store, "hm-settings.json")
        os.replace(self.shell.settings, real)
        os.symlink(real, self.shell.settings)
        self.read_only(store)
        before, session = read(real), read(self.shell.session)
        self.assertTrue(self.shell.run())
        self.assertEqual(read(real), before)
        self.assertEqual(read(self.shell.session), session)
        self.assertEqual(len([c for c in self.shell.calls if c[1] == "set"]), 1)

    def test_missing_or_broken_files_are_left_alone(self):
        os.remove(self.shell.manifest)
        os.remove(self.shell.session)
        with open(self.shell.settings, "w") as f:
            f.write("{ not json")
        self.assertTrue(self.shell.run())
        with open(self.shell.settings) as f:
            self.assertEqual(f.read(), "{ not json")

    def test_uninstall_removes_the_state_file_only(self):
        # The first-use tips seen, in DMS's plugin state file beside session.json
        folder = os.path.join(os.path.dirname(self.shell.session), "plugins")
        os.makedirs(folder, exist_ok=True)
        mine, other = os.path.join(folder, ID + "_state.json"), os.path.join(folder, "abyss_state.json")
        write(mine, {"tipsSeen": 31})
        write(other, {"x": 1})
        self.assertFalse(self.shell.run())
        self.assertTrue(os.path.exists(mine))
        os.remove(self.shell.manifest)
        self.assertTrue(self.shell.run())
        self.assertEqual([os.path.exists(mine), read(other)], [False, {"x": 1}])

    def test_uninstall_removes_the_loopback_link(self):
        os.remove(self.shell.manifest)
        self.assertTrue(self.shell.run())
        self.assertFalse(os.path.lexists(self.shell.link))

    def test_the_loopback_link_stays_while_installed(self):
        self.assertFalse(self.shell.run())
        self.assertEqual(os.readlink(self.shell.link), "/dev/fd/3")

    def test_other_files_in_runtime_are_left(self):
        os.remove(self.shell.manifest)
        os.remove(self.shell.link)
        # A plain file of that name, then a link that points elsewhere: not Orbit's
        with open(self.shell.link, "w") as f:
            f.write("someone else's")
        self.assertTrue(self.shell.run())
        with open(self.shell.link) as f:
            self.assertEqual(f.read(), "someone else's")
        os.remove(self.shell.link)
        os.symlink("/dev/fd/4", self.shell.link)
        self.shell.run()
        self.assertEqual(os.readlink(self.shell.link), "/dev/fd/4")

    def test_no_or_relative_runtime_removes_nothing(self):
        os.remove(self.shell.manifest)
        cwd = os.getcwd()
        self.addCleanup(os.chdir, cwd)
        os.chdir(os.path.dirname(self.shell.runtime))
        for runtime in ("", "run"):
            U.sweep(ID, self.shell.manifest, self.shell.cache, self.shell.settings, self.shell.plugin_settings, self.shell.session, grace=0, run=self.shell.dms, runtime=runtime)
            self.assertEqual(os.readlink(self.shell.link), "/dev/fd/3")

    def test_bad_arguments_erase_nothing(self):
        os.remove(self.shell.manifest)
        s = self.shell
        # Cache folder not named after the plugin
        self.assertFalse(U.sweep(ID, s.manifest, os.path.dirname(s.cache), s.settings, s.plugin_settings, s.session, grace=0))
        self.assertFalse(U.sweep("../x", s.manifest, s.cache, s.settings, s.plugin_settings, s.session, grace=0))
        self.assertFalse(U.sweep(ID, "relative/plugin.json", s.cache, s.settings, s.plugin_settings, s.session, grace=0))
        self.assertFalse(U.sweep(ID, s.manifest, s.cache, "settings.json", s.plugin_settings, s.session, grace=0))
        self.assertTrue(os.path.isdir(s.cache))
        self.assertIn(ID, read(s.plugin_settings))


class KeysTest(unittest.TestCase):
    def test_uninstall_gives_the_volume_keys_back(self):
        s = Shell()
        self.addCleanup(s.tmp.cleanup)
        os.remove(s.manifest)
        self.assertTrue(s.run())
        # Only the volume key still bound to Orbit, never another shortcut,
        # set back to DMS's own action with the step it had
        self.assertEqual([c for c in s.calls if c[1] == "set"], [["keybinds", "set", "niri", "XF86AudioRaiseVolume", "spawn dms ipc call audio increment 5", "--allow-when-locked", "--json"]])
        self.assertEqual([c for c in s.calls if c[1] == "reset"], [])

    def test_nothing_reset_while_installed(self):
        s = Shell()
        self.addCleanup(s.tmp.cleanup)
        s.run()
        self.assertEqual(s.calls, [])

    def test_unreadable_listing_resets_nothing(self):
        self.assertEqual(U.give_back_keys(ID, lambda a: None), [])
        self.assertEqual(U.give_back_keys(ID, lambda a: "not json"), [])


class IdTest(unittest.TestCase):
    def test_ids(self):
        self.assertTrue(U.mine(ID, ID))
        self.assertTrue(U.mine(ID, ID + ":compact"))
        self.assertTrue(U.mine(ID, "plugin_" + ID))
        self.assertFalse(U.mine(ID, ID + "Fake"))
        self.assertFalse(U.mine(ID, "battery"))
        self.assertFalse(U.mine(ID, None))


if __name__ == "__main__":
    unittest.main()
