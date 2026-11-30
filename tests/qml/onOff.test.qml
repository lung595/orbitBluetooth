import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of Bluetooth's power in the scene (OrbitOnOff): turn() only asks BlueZ;
// the implosion and the big bang play when the adapter really changes state,
// end on their own, keep the steps coming meanwhile, and snap with Reduce
// motion or once the scene is hidden. A refused "Turn on" says why after 3 s.
// An adapter that comes or goes (a login, a dongle) plays nothing.
// Made-up devices. Run with tests/qml/run.sh.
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
        // The desktop with nobody around: the clock is off, so only the
        // one-shot keeps the steps coming
        freezeWhenIdle: true
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }
    // A dongle plugged in later
    QtObject {
        id: dongle
        property bool discovering: false
    }
    // The scene settled while a one-shot was playing (its clock would stop)
    property bool settledWhileBusy: false
    Connections {
        target: scene
        function onSettledChanged() {
            if (scene.settled && scene.onOff.busy)
                h.settledWhileBusy = true;
        }
    }

    // Each step runs, then the next one comes `then` ms later
    readonly property var steps: [
        {
            "then": 300,
            "run": () => {
                SettingsData.reduceMotion = false;
                // Asked, but BlueZ has not answered (or refused): nothing plays
                scene.onOff.turn(false);
            }
        },
        {
            "then": 400,
            "run": () => {
                tally.check("turn(false) asks BlueZ", BluetoothService.log.indexOf("power false") >= 0, true);
                tally.check("...and notes when, for the drops that follow", Date.now() - scene.onOff.offAskedAt < 1000, true);
                tally.check("...and plays nothing until the adapter changes", [scene.onOff.phase, scene.onOff.busy], ["", false]);
                BluetoothService.enabled = false;
                tally.check("the adapter goes off: the implosion starts", [scene.onOff.phase, scene.onOff.busy, scene.onOff.imploding, scene.onOff.banging], ["implode", true, true, false]);
            }
        },
        {
            "then": 1100,
            "run": () => {
                tally.check("0.4 s in it is still playing", scene.onOff.busy && scene.onOff.t > 0.1 && scene.onOff.t < 0.9, true);
                tally.check("the off notice waits for it", h.notice(), false);
            }
        },
        {
            "then": 3300,
            "run": () => {
                tally.check("the steps kept coming to the end", h.settledWhileBusy, false);
                tally.check("1.5 s in it is over", [scene.onOff.phase, scene.onOff.busy, scene.onOff.t], ["", false, 1]);
                tally.check("the off notice shows", h.notice(), true);
                // "Turn on", but the adapter stays off (rfkill, a switch)
                BluetoothService.log = [];
                scene.onOff.turn(true);
            }
        },
        {
            "then": 400,
            "run": () => {
                tally.check("turn(true) asks BlueZ", BluetoothService.log, ["power true"]);
                tally.check("a refusal plays nothing", [scene.onOff.phase, scene.onOff.busy], ["", false]);
                tally.check("and the scene is at rest again", scene.settled, true);
                tally.check("3 s later the scene says why", scene.note?.title, "Bluetooth stayed off");
                BluetoothService.enabled = true;
                tally.check("the adapter comes on: the big bang starts", [scene.onOff.phase, scene.onOff.banging, scene.onOff.imploding], ["bang", true, false]);
            }
        },
        {
            "then": 1500,
            "run": () => {
                tally.check("the bang is still on at 0.4 s (it lasts 1.5 s)", scene.onOff.busy, true);
            }
        },
        {
            "then": 300,
            "run": () => {
                tally.check("and over at 1.9 s", [scene.onOff.phase, scene.onOff.busy], ["", false]);
                // Hidden in the middle of an implosion: it stops at once
                BluetoothService.enabled = false;
            }
        },
        {
            "then": 300,
            "run": () => {
                tally.check("playing", scene.onOff.busy, true);
                scene.active = false;
                tally.check("hidden: it stops at once", [scene.onOff.phase, scene.onOff.busy], ["", false]);
                scene.active = true;
            }
        },
        {
            "then": 300,
            "run": () => {
                SettingsData.reduceMotion = true;
                BluetoothService.enabled = true;
                tally.check("Reduce motion: the big bang snaps", [scene.onOff.phase, scene.onOff.busy], ["", false]);
                BluetoothService.enabled = false;
                tally.check("Reduce motion: the implosion snaps", [scene.onOff.phase, scene.onOff.busy], ["", false]);
            }
        },
        {
            "then": 2100,
            "run": () => {
                BluetoothService.log = [];
                BluetoothService.available = false;
                scene.onOff.turn(true);
                tally.check("no adapter: nothing is asked", BluetoothService.log, []);
                // A dongle plugged in: Quickshell shows it first, then reads it is on
                SettingsData.reduceMotion = false;
                BluetoothService.adapter = dongle;
                BluetoothService.available = true;
                BluetoothService.enabled = true;
                tally.check("a new adapter coming up on is no switch: no big bang", [scene.onOff.phase, scene.onOff.busy], ["", false]);
            }
        },
        {
            "then": 1600,
            "run": () => {
                BluetoothService.enabled = false;
                tally.check("2 s on, the same adapter switched off elsewhere implodes", scene.onOff.phase, "implode");
            }
        },
        {
            "then": 1600,
            "run": () => {
                BluetoothService.enabled = true;
                tally.check("and bangs back on", scene.onOff.phase, "bang");
            }
        },
        {
            "then": 0,
            "run": () => {
                // Unplugged while on
                BluetoothService.adapter = null;
                BluetoothService.available = false;
                BluetoothService.enabled = false;
                tally.check("the adapter gone is no switch: no implosion", [scene.onOff.phase, scene.onOff.busy], ["", false]);
            }
        }
    ]

    // The off notice (AdapterNotice) is the column that says "Bluetooth is off"
    function notice() {
        return find(scene, i => i.hasOwnProperty("scene") && i.hasOwnProperty("spacing") && i.children.some(c => c.text === "Bluetooth is off"))?.visible ?? false;
    }
    function find(item, test) {
        if (test(item))
            return item;
        for (const c of item.children) {
            const f = find(c, test);
            if (f)
                return f;
        }
        return null;
    }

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
