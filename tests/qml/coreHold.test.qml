import QtQuick
import QtTest
import "components/scene"

// The host core's hold (CoreHold): a click under 0.3 s is the core's click (a
// scan; nothing while Bluetooth is off; the core back from behind a group), a
// hold let go before 1 s drains its arc and does nothing, a full second arms it
// with a tick and the release switches Bluetooth; sliding off cancels. The
// Timer runs only until the hold is armed. Real mouse events (QtTest) on the
// real OrbitCore, off screen, with a stand-in scene that only counts what is
// asked of it. Run with tests/qml/run.sh.
Item {
    id: h
    width: 300
    height: 300

    Item {
        id: scene
        anchors.fill: parent
        readonly property NightColors night: NightColors {}
        property bool btOn: true
        property bool cardOpen: false
        property bool motion: true
        property real clock: 0
        property real coreSize: 100
        property var deviceMap: ({})
        property var prefs: ({
                "hostGlyph": "laptop"
            })
        property var log: []
        property var centre: QtObject {
            property bool hostAway: false
            property var host: ({
                    "x": 150,
                    "y": 150,
                    "scale": 1
                })
            function recall() {
                scene.log.push("recall");
            }
        }
        property var onOff: QtObject {
            property bool busy: false
            readonly property real coreScale: 1
            readonly property real cold: scene.btOn ? 0 : 1
            function turn(on) {
                scene.log.push("turn " + on);
            }
        }
        property var sounds: QtObject {
            function play(name) {
                scene.log.push("sound " + name);
            }
        }
        function startScan() {
            log.push("scan");
        }
        function emitWave(outward) {
            log.push("wave");
        }
        OrbitCore {
            id: core
            scene: scene
            world: QtObject {
                function bodyAt(x, y) {
                    return null;
                }
            }
        }
    }

    TestCase {
        id: mouse
        name: "coreHold"
        when: false
    }

    Tally {
        id: tally
    }
    // What happened since the last call
    function took() {
        const l = scene.log;
        scene.log = [];
        return l;
    }

    function run() {
        const hold = core.children.find(c => "armed" in c);
        const c = core.width / 2;
        tally.check("at rest: no Timer, no arc", [hold.pressed, hold.sweep], [false, 0]);

        mouse.mouseClick(core, c, c);
        // The scan sphere answers the click: no connection wave on top of it
        tally.check("a click scans, with no wave", took(), ["scan"]);

        // Let go at 0.6 s: the arc drains, nothing happens
        mouse.mousePress(core, c, c);
        mouse.wait(150);
        tally.check("0.15 s in: still a click, no arc", hold.sweep, 0);
        mouse.wait(450);
        tally.check("0.6 s in: the arc fills, not armed", [hold.sweep > 0.2 && hold.sweep < 0.8, hold.armed], [true, false]);
        mouse.mouseRelease(core, c, c);
        tally.check("let go early: nothing happens, the arc drains", [took(), hold.sweep > 0], [[], true]);
        mouse.wait(400);
        tally.check("...and is gone", hold.sweep, 0);

        // Held a full second: armed with a tick, the release turns it off
        mouse.mousePress(core, c, c);
        mouse.wait(1100);
        tally.check("1 s: armed, the tick, the arc full", [hold.armed, took(), hold.sweep], [true, ["sound snap"], 1]);
        mouse.mouseRelease(core, c, c);
        tally.check("the release turns Bluetooth off", took(), ["turn false"]);
        tally.check("nothing is left drawn", hold.sweep, 0);

        // Armed, then slid off the core: nothing
        mouse.mousePress(core, c, c);
        mouse.wait(1100);
        took();
        mouse.mouseMove(core, c + core.width, c);
        mouse.mouseRelease(core, c + core.width, c);
        tally.check("slid off the core: nothing", took(), []);

        // The rim is not the core's: the press goes through
        mouse.mousePress(core, c + core.width * 0.45, c);
        mouse.wait(1100);
        mouse.mouseRelease(core, c + core.width * 0.45, c);
        tally.check("a press on the rim does nothing", [took(), hold.pressed], [[], false]);

        // Off: a click does nothing, the hold turns it on
        scene.btOn = false;
        mouse.mouseClick(core, c, c);
        tally.check("off: a click does nothing", took(), []);
        mouse.mousePress(core, c, c);
        mouse.wait(1100);
        mouse.mouseRelease(core, c, c);
        tally.check("off: the hold turns Bluetooth on", took(), ["sound snap", "turn true"]);

        // While the adapter is being switched, the core waits
        scene.onOff.busy = true;
        mouse.mousePress(core, c, c);
        mouse.wait(1100);
        mouse.mouseRelease(core, c, c);
        tally.check("one switch at a time", took(), []);
        scene.onOff.busy = false;

        // Behind a group, a click brings the core back
        scene.btOn = true;
        scene.centre.hostAway = true;
        mouse.mouseClick(core, c, c);
        tally.check("behind a group: the click brings it back", took(), ["recall"]);
        scene.centre.hostAway = false;

        // Reduce motion: a hold let go early leaves no arc
        scene.motion = false;
        mouse.mousePress(core, c, c);
        mouse.wait(600);
        mouse.mouseRelease(core, c, c);
        tally.check("Reduce motion: no drain, the arc is gone at once", [took(), hold.sweep], [[], 0]);

        tally.finish();
    }
    Component.onCompleted: Qt.callLater(run)
}
