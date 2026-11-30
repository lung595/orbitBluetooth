import QtQuick
import QtTest
import "components/scene"
import "components/scene/ScanWave.js" as ScanWave

// Test of the Scan chip (3.0): idle it shows a dim dot and "Scan"; scanning,
// an arc that turns once per scan wave from the moment the scan started (and
// stands still under Reduce motion), the count of strangers found, and, under
// the pointer, a stop square of the same size, so the chip keeps its width;
// a click starts or stops the scan. Real pointer events (QtTest) on the real
// chip; the scene is a stand-in with only what the chip reads. Run with
// tests/qml/run.sh.
Item {
    id: h
    width: 300
    height: 200

    NightColors {
        id: night
    }
    QtObject {
        id: fake
        property bool glass: false
        property real height: h.height
        property bool btOn: true
        property bool cardOpen: false
        property bool interacting: false
        property bool discovering: false
        property bool active: true
        property bool motion: true
        property real fxTime: 0
        property real scanFrom: -10
        property int foundCount: 0
        readonly property var night: night
        property var calls: []
        function startScan() {
            calls = calls.concat(["start"]);
            discovering = true;
        }
        function stopScan() {
            calls = calls.concat(["stop"]);
            discovering = false;
        }
    }
    ScanChip {
        id: chip
        scene: fake
    }

    // Only here for its mouse events: left to run (`when` true) it would find
    // no test function, finish and quit the whole test before the steps
    TestCase {
        id: mouse
        name: "scanChip"
        when: false
    }
    Tally {
        id: tally
    }
    function named(item, name) {
        for (const child of item.children) {
            if (child.objectName === name)
                return child;
            const found = named(child, name);
            if (found)
                return found;
        }
        return null;
    }
    function label(item) {
        for (const child of item.children) {
            if (typeof child.text === "string")
                return child.text;
            const found = label(child);
            if (found !== null)
                return found;
        }
        return null;
    }
    readonly property var dot: named(chip, "scanDot")
    readonly property var arc: named(chip, "scanArc")
    readonly property var stop: named(chip, "scanStop")
    function marks() {
        return [dot.visible, arc.visible, stop.visible];
    }
    function near(a, b) {
        return Math.abs(a - b) < 0.5;
    }

    function run() {
        tally.check("idle: a dim dot and Scan", [marks(), label(chip)], [[true, false, false], "Scan"]);
        mouse.mouseClick(chip, chip.width / 2, chip.height / 2);
        tally.check("a click starts a scan", fake.calls, ["start"]);
        // A frame for the row's layout, then a move, so the pointer is tracked
        mouse.wait(30);
        mouse.mouseMove(chip, chip.width / 2 + 2, chip.height / 2);
        mouse.wait(30);
        const wide = chip.width;
        tally.check("scanning under the pointer: a stop square instead of the arc", [marks(), label(chip)], [[false, false, true], "Scanning"]);
        mouse.mouseMove(h, 5, h.height - 5);
        mouse.wait(30);
        tally.check("the pointer gone: the arc is back", marks(), [false, true, false]);
        tally.check("the swap never changes the chip's width", chip.width, wide);
        fake.foundCount = 3;
        tally.check("the strangers found are counted", label(chip), "Scanning · 3");

        fake.scanFrom = 2;
        fake.fxTime = 2;
        tally.check("as the scan starts, the head is at 12 o'clock", near(arc.rotation, 0), true);
        fake.fxTime = 2 + ScanWave.EVERY / 4;
        tally.check("a quarter of a wave later, a quarter turn", near(arc.rotation, 90), true);
        fake.fxTime = 2 + ScanWave.EVERY * 3 + ScanWave.EVERY / 2;
        tally.check("one turn per wave", near(arc.rotation, 180), true);
        fake.motion = false;
        tally.check("Reduce motion: the arc stands still", arc.rotation, 0);
        fake.motion = true;

        mouse.mouseClick(chip, chip.width / 2, chip.height / 2);
        tally.check("a click while scanning stops it", fake.calls, ["start", "stop"]);
        tally.check("back to the dot and Scan", [marks(), label(chip)], [[true, false, false], "Scan"]);
        tally.finish();
    }
    Component.onCompleted: Qt.callLater(run)
}
