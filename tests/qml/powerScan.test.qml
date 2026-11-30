import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "components/scene/ScanWave.js" as ScanWave
import "components/pairing/Offers.js" as Offers
import "mock"
import "mock/Devices.js" as Devices

// Test of where Bluetooth's power meets the scan (3.0): turned off mid-scan,
// no wave is left in flight, the Scan chip goes, nothing pings and the offer
// card on screen ends without counting as waved away; turned back on with a
// scan, the first wave waits for the big bang to end, the devices thrown out
// of the core (even one BlueZ listed while off) are not new comets, and the
// waves ping again once they are back on the orbit.
// The real scene, made-up devices; the card's 12 s are shortened. Settings
// writes reload the preferences at once, as DMS does. Run with tests/qml/run.sh.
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
        // Five, so the new ones stay under the 8 devices shown
        previewDevices: Devices.list(false, 0).slice(0, 5)
        audioRoute: route
    }
    Tally {
        id: tally
    }
    Connections {
        target: PluginService
        function onSavedChanged() {
            SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, PluginService.saved);
            PluginService.pluginDataChanged("orbitBluetooth");
        }
    }

    readonly property int day: 20000
    readonly property string buds: "02:00:00:00:30:01"
    readonly property string headset: "02:00:00:00:30:03"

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
    // The Scan chip: the item around its arc that says whether it shows
    function chip() {
        let i = find(scene, c => c.objectName === "scanArc");
        while (i && i.shown === undefined)
            i = i.parent;
        return i;
    }
    function bodies() {
        return scene.world.bodyList();
    }
    function body(address) {
        return bodies().find(b => b.address === address);
    }
    function fresh(b) {
        return find(b, i => i.fresh !== undefined && i.flying !== undefined).fresh;
    }
    function entry(address) {
        return (PluginService.state.offerMemory || {})[Offers.tag(address)];
    }
    // Whether a wave or an echo still shows, and the last wave born (-1: none yet)
    function waves() {
        return ScanWave.busy(scene.fxTime, scene.scanFrom, scene.scanUntil);
    }
    function lastWave() {
        return ScanWave.lastK(scene.fxTime, scene.scanFrom, scene.scanUntil);
    }
    function add(device) {
        scene.previewDevices = scene.previewDevices.concat([device]);
        scene.refresh();
    }

    property real pingAt: 0

    readonly property var steps: [
        {
            "then": 3300,
            "run": () => {
                SettingsData.reduceMotion = false;
                h.offer.today = () => h.day;
                for (const r of h.offer.resources)
                    if (r.interval === 12000)
                        r.interval = 400;
                BluetoothService.discovering = true;
            }
        },
        {
            // Before the card's 400 ms are up
            "then": 100,
            "run": () => {
                h.add(Devices.make(h.buds, "Pulse Buds", "audio-headset", false, false, 0));
                tally.check("scanning: new earbuds get the card", scene.offerAddress, h.buds);
            }
        },
        {
            "then": 2400,
            "run": () => {
                tally.check("scanning: the waves flew and pinged, the chip shows", [h.waves(), scene.scanPingAt > 0, h.chip().shown], [true, true, true]);
                // BlueZ stops discovery as it powers the adapter off
                BluetoothService.enabled = false;
                BluetoothService.discovering = false;
                tally.check("off: no wave left in flight, none busy", [h.waves(), scene.scanBusy, h.lastWave()], [false, false, -1]);
                tally.check("off: the chip goes", h.chip().shown, false);
                tally.check("off: the card goes with the device", scene.offerAddress, "");
                h.pingAt = scene.scanPingAt;
                // BlueZ lists a stranger while off: nothing shows it yet
                h.add(Devices.make(h.headset, "Studio Headset", "audio-headphones", false, false, 0));
            }
        },
        {
            "then": 800,
            "run": () => {
                tally.check("off: the card's timeout never counted it as waved away", h.entry(h.buds).u, 0);
                tally.check("off: nothing pinged", scene.scanPingAt, h.pingAt);
                tally.check("off and at rest: no device left", h.bodies().length, 0);
                BluetoothService.enabled = true;
                // The view asks for its scan at once; BlueZ answers during the bang
                BluetoothService.discovering = true;
                tally.check("on with a scan: the big bang plays", scene.onOff.phase, "bang");
                tally.check("the first wave waits for the bang's end", [scene.scanFrom, scene.scanFrom > scene.fxTime], [scene.onOff.endsAt, true]);
            }
        },
        {
            "then": 800,
            "run": () => {
                tally.check("mid-bang: the devices are out, no wave yet, nothing pinged", [h.bodies().length > 0, scene.onOff.banging, h.lastWave(), scene.scanPingAt], [true, true, -1, h.pingAt]);
                tally.check("mid-bang: thrown out by the bang, none is a new comet", h.bodies().filter(b => h.fresh(b)).length, 0);
                tally.check("even the one listed while off", [!!h.body(h.headset), h.fresh(h.body(h.headset))], [true, false]);
                tally.check("the chip turns while it waits", h.chip().shown, true);
            }
        },
        {
            "then": 2500,
            "run": () => {
                tally.check("after the bang: the waves fly", [scene.onOff.busy, h.lastWave() >= 0, h.waves()], [false, true, true]);
            }
        },
        {
            "then": 0,
            "run": () => {
                tally.check("and ping again, from the first wave on", scene.scanPingAt >= scene.scanFrom, true);
                BluetoothService.discovering = false;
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
