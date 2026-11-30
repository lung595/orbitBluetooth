import QtQuick
import QtTest
import "components/scene"

// Test of the orbit's keys (OrbitFocus): S starts and stops the scan, B
// switches Bluetooth (not while a switch plays or a card is open), H opens
// and closes the hidden list, ? unfolds the legend; none of them while a
// name is typed, while the menu has the keyboard or in the narrow list.
// Escape lets go of a drag first, and folds the legend last. Real key presses (QtTest) on a stand-in scene that only
// counts what is asked of it. Run with tests/qml/run.sh.
Item {
    id: h
    width: 300
    height: 300

    property var calls: []
    Item {
        id: scene
        anchors.fill: parent
        property bool active: true
        property bool renaming: false
        property bool menuOpen: false
        property bool listMode: false
        property bool discovering: false
        property bool btOn: true
        property bool hiddenOpen: false
        property bool helpOpen: false
        property var dragBody: null
        property var focusBody: null
        readonly property bool cardOpen: !!focusBody || hiddenOpen
        readonly property var radar: ({
                "open": false
            })
        readonly property var onOff: QtObject {
            property bool busy: false
            function turn(on) {
                h.calls = h.calls.concat(["bt " + on]);
            }
        }
        function startScan() {
            discovering = true;
        }
        function stopScan() {
            discovering = false;
        }
        function openHidden() {
            hiddenOpen = true;
        }
        function closeHidden() {
            hiddenOpen = false;
        }
        function cancelDrag() {
            h.calls = h.calls.concat(["cancel"]);
            dragBody = null;
        }
        function wake() {
        }
    }
    OrbitFocus {
        id: focusCtl
        scene: scene
        menu: QtObject {
            function close() {
                scene.menuOpen = false;
            }
        }
    }
    TestCase {
        id: keys
        name: "sceneKeys"
        when: false
    }
    Tally {
        id: tally
    }
    function state() {
        return [scene.discovering, scene.hiddenOpen, scene.helpOpen, h.calls];
    }
    function run() {
        scene.forceActiveFocus();
        keys.keyClick(Qt.Key_S);
        tally.check("S starts the scan", scene.discovering, true);
        keys.keyClick(Qt.Key_S);
        tally.check("S again stops it", scene.discovering, false);
        keys.keyClick(Qt.Key_H);
        tally.check("H opens the hidden list", scene.hiddenOpen, true);
        keys.keyClick(Qt.Key_H);
        tally.check("H again closes it", scene.hiddenOpen, false);
        keys.keyClick(Qt.Key_Question, Qt.ShiftModifier);
        tally.check("? unfolds the legend", scene.helpOpen, true);
        keys.keyClick(Qt.Key_B);
        tally.check("B switches Bluetooth off", h.calls, ["bt false"]);
        h.calls = [];
        scene.onOff.busy = true;
        keys.keyClick(Qt.Key_B);
        tally.check("B waits for the implosion or the big bang to end", h.calls, []);
        scene.onOff.busy = false;
        scene.focusBody = {};
        keys.keyClick(Qt.Key_B);
        tally.check("B does nothing under an open card", h.calls, []);
        scene.focusBody = null;
        for (const block of ["renaming", "menuOpen", "listMode", "dragBody"]) {
            scene[block] = true;
            for (const k of [Qt.Key_S, Qt.Key_H, Qt.Key_B])
                keys.keyClick(k);
            tally.check("no key while " + block, [focusCtl.key("?"), h.state()], [false, [false, false, true, []]]);
            scene[block] = false;
        }
        scene.active = false;
        tally.check("no key while the view is closed", focusCtl.keysOn, false);
        scene.active = true;
        // Escape: the drag first, then one level at a time, the legend last
        scene.dragBody = {};
        scene.hiddenOpen = true;
        keys.keyClick(Qt.Key_Escape);
        tally.check("Escape lets go of the drag, nothing else", [scene.dragBody, h.state()], [null, [false, true, true, ["cancel"]]]);
        keys.keyClick(Qt.Key_Escape);
        tally.check("then closes the hidden list", h.state(), [false, false, true, ["cancel"]]);
        keys.keyClick(Qt.Key_Escape);
        tally.check("then folds the legend", scene.helpOpen, false);
    }

    Timer {
        interval: 200
        running: true
        onTriggered: {
            h.run();
            tally.finish();
        }
    }
    Timer {
        interval: 20000
        running: true
        onTriggered: {
            print("FAIL timed out: a step threw");
            Qt.exit(1);
        }
    }
}
