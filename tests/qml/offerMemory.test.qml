import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "components/pairing/Offers.js" as Offers
import "mock"
import "mock/Devices.js" as Devices

// Test of the new-device offer's memory (3.0) on the real scene: new named
// headphones that show up while scanning get the Connect card, a mouse does
// not; the × keeps a device quiet for a week (paler in the orbit, no card);
// a card left untouched until its timeout counts the same, but not when the
// view was closed meanwhile; a second new device waits for the first card to
// end; a device that gets paired is let go. Settings writes reload the
// preferences at once, as DMS does. Made-up devices; the card's 12 s are
// shortened. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        // Four, so the new ones stay under the 8 devices shown
        previewDevices: Devices.list(false, 0).slice(0, 4)
        audioRoute: route
    }
    Tally {
        id: tally
    }
    // DMS's PluginService reloads every surface's settings on a write
    Connections {
        target: PluginService
        function onSavedChanged() {
            SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, PluginService.saved);
            PluginService.pluginDataChanged("orbitBluetooth");
        }
    }

    readonly property int day: 20000
    readonly property string buds: "02:00:00:00:30:01"
    readonly property string speaker: "02:00:00:00:30:02"
    readonly property string headset: "02:00:00:00:30:03"
    readonly property string mouse: "02:00:00:00:30:04"
    function find(from, test) {
        for (const item of from.children) {
            if (test(item))
                return item;
            const inside = find(item, test);
            if (inside)
                return inside;
        }
        return null;
    }
    readonly property var offer: find(scene, i => i._primed !== undefined && i._seen !== undefined)
    function add(devices) {
        scene.previewDevices = scene.previewDevices.concat(devices);
        scene.refresh();
    }
    function entry(address) {
        return (PluginService.state.offerMemory || {})[Offers.tag(address)];
    }
    function body(address) {
        return scene.world.bodyList().find(b => b.address === address);
    }

    readonly property var steps: [
        {
            "then": 3300,
            "run": () => {
                h.offer.today = () => h.day;
                for (const r of h.offer.resources)
                    if (r.interval === 12000)
                        r.interval = 400;
                BluetoothService.discovering = true;
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("the devices around at opening are not offered", scene.offerAddress, "");
                h.add([Devices.make(h.mouse, "Desk Mouse", "input-mouse", false, false, 0)]);
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("a new mouse is not offered (audio only)", scene.offerAddress, "");
                tally.check("nor remembered", h.entry(h.mouse), undefined);
                h.add([Devices.make(h.buds, "Pulse Buds", "audio-headset", false, false, 0)]);
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("new named earbuds while scanning: the card", scene.offerAddress, h.buds);
                tally.check("remembered as a hash, seen one day", h.entry(h.buds), {
                    "t": h.day,
                    "s": 1,
                    "i": 0,
                    "u": 0
                });
                tally.check("not quiet yet: drawn as usual", h.body(h.buds).quiet, false);
                scene.dismissOffer();
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("the ×: the card goes", scene.offerAddress, "");
                tally.check("and the device is quiet for 7 days", h.entry(h.buds).u, h.day + 7);
                tally.check("so it is drawn paler", h.body(h.buds).quiet, true);
                // Two at once: the second waits for the first card to end
                h.add([Devices.make(h.speaker, "Pocket Speaker", "audio-speakers", false, false, 0), Devices.make(h.headset, "Studio Headset", "audio-headphones", false, false, 0)]);
            }
        },
        {
            // Closed for a moment, reopened before the card's 400 ms are up
            "then": 100,
            "run": () => {
                tally.check("two new devices: one card", scene.offerAddress, h.speaker);
                scene.active = false;
            }
        },
        {
            "then": 350,
            "run": () => {
                scene.active = true;
            }
        },
        {
            // The second card shows when the first times out, and stays 400 ms
            "then": 400,
            "run": () => {
                tally.check("the view closed before the timeout: not counted", h.entry(h.speaker).u, 0);
                tally.check("the other device's card came next", scene.offerAddress, h.headset);
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("left untouched until its timeout: counted as closed", h.entry(h.headset).u, h.day + 7);
                tally.check("the card is gone", scene.offerAddress, "");
                h.offer.today = () => h.day + 1;
                scene.previewDevices = scene.previewDevices.map(d => d.address === h.buds ? Object.assign({}, d, {
                            "paired": true,
                            "bonded": true
                        }) : d);
                scene.refresh();
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("paired since: let go", h.entry(h.buds), undefined);
                tally.check("and drawn as usual", h.body(h.buds).quiet, false);
                tally.check("the others count a second day", h.entry(h.speaker).s, 2);
                tally.check("a quiet device is still quiet the next day", h.offer.quiet(h.headset), true);
                SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
                    "offerNew": false
                });
                PluginService.pluginDataChanged("orbitBluetooth");
            }
        },
        {
            "then": 0,
            "run": () => {
                tally.check("offers off: nothing is drawn paler", h.body(h.headset).quiet, false);
            }
        }
    ]
    property int at: 0
    Timer {
        id: clock
        onTriggered: h.next()
    }
    function next() {
        if (at >= steps.length) {
            tally.finish();
            return;
        }
        const step = steps[at++];
        step.run();
        clock.interval = Math.max(1, step.then);
        clock.start();
    }
    Component.onCompleted: Qt.callLater(next)
}
