import QtQuick
import qs.Services
import "components/common"
import "components/scene"
import "components/scene/Coach.js" as Coach

// Test of the first-use tips: the three bubbles of a first launch come in
// order, a click shows the next and a bubble seen never comes back; none
// while a card is open. Then the arrow over a device plays once, is seen
// for good when it ends, and comes back only as a ghost after a still
// hover. And Prefs keeps what was seen in DMS's plugin state, never in the
// settings. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 400

    // Only what the tips read of the scene
    QtObject {
        id: prefs
        property int tipsSeen: 0
        function seeTips(bits) {
            tipsSeen |= bits;
        }
    }
    QtObject {
        id: fake
        property real cx: 260
        property real cy: 200
        property real coreSize: 60
        property real ringCy: 205
        property real ringRy: 60
        property real holeX: 260
        property real holeY: 360
        property real bodySize: 50
        property bool motion: false
        property var pointedBody: null
        readonly property var prefs: prefs
        readonly property NightColors night: NightColors {}
    }
    property var facts: ({
            "awake": true,
            "btOn": true
        })

    FirstBubbles {
        id: bubbles
        scene: fake
        facts: h.facts
    }
    GestureHint {
        id: gesture
        scene: fake
        facts: h.facts
    }

    Prefs {
        id: realPrefs
    }

    Tally {
        id: tally
    }

    readonly property var device: ({
            "phase": "idle",
            "role": "",
            "device": ({}),
            "connected": false,
            "leaving": false,
            "px": 100,
            "py": 200,
            "diameter": 50,
            "baseScale": 1
        })

    Component.onCompleted: {
        const before = JSON.stringify(PluginService.saved);
        PluginService.savePluginState("orbitBluetooth", "tipsSeen", 0);
        tally.check("Prefs reads the plugin state", realPrefs.tipsSeen, 0);
        realPrefs.seeTips(Coach.RING);
        tally.check("and writes it there, not in the settings", [PluginService.state.tipsSeen, JSON.stringify(PluginService.saved)], [Coach.RING, before]);
        tally.check("first launch: drag to the center", [bubbles.which, bubbles.step], [Coach.CENTER, 1]);
        h.facts = {
            "awake": true,
            "btOn": true,
            "cardOpen": true
        };
        tally.check("none while a card is open", bubbles.which, 0);
        h.facts = {
            "awake": true,
            "btOn": true
        };
        fake.pointedBody = h.device;
        tally.check("no arrow while a bubble waits", gesture.tip, null);
        bubbles.next();
        tally.check("a click: the ring", bubbles.which, Coach.RING);
        bubbles.next();
        bubbles.next();
        tally.check("the last one closes them for good", [bubbles.which, prefs.tipsSeen], [0, Coach.CENTER | Coach.RING | Coach.HOLE]);
        tally.check("over a device: the arrow plays", [!!gesture.playing, gesture.playing?.out], [true, false]);
    }

    Timer {
        interval: 1600
        running: true
        onTriggered: {
            tally.check("once played, it is seen for good", [gesture.playing, !!(prefs.tipsSeen & Coach.CONNECT), gesture.shownTip], [null, true, null]);
            gesture.still = true;
            tally.check("after a still hover, its ghost", [!!gesture.shownTip, gesture.shownTip?.animated], [true, false]);
            fake.pointedBody = null;
            tally.check("no device, no arrow", gesture.shownTip, null);
            tally.finish();
        }
    }
    Timer {
        interval: 20000
        running: true
        onTriggered: {
            print("FAIL timed out");
            Qt.exit(1);
        }
    }
}
