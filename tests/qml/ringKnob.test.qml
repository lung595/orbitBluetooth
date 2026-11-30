import QtQuick
import QtTest
import "components/scene"
import "components/scene/Knob.js" as Knob

// The ring as a radio knob (RingKnob): turned from ON to OFF and let go there,
// it turns Bluetooth off, and back the other way it turns it on; staying on the
// far end does nothing until the release, turning back before it cancels, and
// each detent ticks. Presses off the ring, the wheel and the hover go to what
// lies below. It stays still while a group plays. Real mouse events (QtTest)
// on the real RingKnob, off screen, with a stand-in scene that only counts what
// is asked of it; the two-finger twist is driven through the knob's own
// functions (no touchpad events here). Run with tests/qml/run.sh.
Item {
    id: h
    width: 400
    height: 300

    // What lies below the knob: it should get what the knob leaves
    MouseArea {
        id: below
        anchors.fill: parent
        hoverEnabled: true
        onPressed: scene.log.push("press below")
        onWheel: scene.log.push("wheel below")
    }

    Item {
        id: scene
        anchors.fill: parent
        readonly property NightColors night: NightColors {}
        property bool btOn: true
        property bool cardOpen: false
        property var dragBody: null
        property bool motion: true
        readonly property real cx: 200
        readonly property real rx: 150
        readonly property real innerNorm: 1
        property var log: []
        property var centre: QtObject {
            property bool shown: false
            readonly property var flat: ({
                    "ringCy": 150,
                    "ringRy": 50
                })
        }
        property var onOff: QtObject {
            property bool busy: false
            function turn(on) {
                scene.log.push("turn " + on);
            }
        }
        property var sounds: QtObject {
            function play(name) {
                scene.log.push("sound " + name);
            }
        }
        RingKnob {
            id: knob
            anchors.fill: parent
            scene: scene
        }
    }

    TestCase {
        id: mouse
        name: "ringKnob"
        when: false
    }

    Tally {
        id: tally
    }
    // How often `turning` changed: a release must not blink it off and on
    property int flips: 0
    Connections {
        target: knob
        function onTurningChanged() {
            h.flips++;
        }
    }
    function took() {
        const l = scene.log;
        scene.log = [];
        return l;
    }
    // The ring's point `deg` degrees round the dial (0 the top, clockwise)
    function at(deg) {
        const a = (deg - 90) * Math.PI / 180;
        return Qt.point(200 + Math.cos(a) * 150, 150 + Math.sin(a) * 50);
    }
    // Drags round the ring from one dial angle to another, 10 degrees a move
    function turn(from, to) {
        const dir = to > from ? 10 : -10;
        for (let d = from + dir; dir > 0 ? d <= to : d >= to; d += dir)
            mouse.mouseMove(scene, at(d).x, at(d).y, -1, Qt.LeftButton);
    }
    function ticks(l) {
        return l.filter(e => e === "sound snap").length;
    }

    function run() {
        tally.check("at rest: nothing turns, no dial", [knob.turning, knob.value, knob.children.find(c => "sourceComponent" in c).item], [false, 0, null]);

        // Top to bottom by the right, then let go on OFF
        mouse.mousePress(scene, at(0).x, at(0).y);
        turn(0, 180);
        tally.check("on OFF: armed, and six detents ticked", [knob.armed, knob.value, ticks(took())], [true, 180, 6]);
        tally.check("the ring is pale there, as when off", Math.round(Knob.warmth(knob.value) * 10) / 10, 0.3);
        mouse.wait(1500);
        tally.check("staying on OFF does nothing", took(), []);
        h.flips = 0;
        mouse.mouseRelease(scene, at(180).x, at(180).y);
        tally.check("the release turns Bluetooth off", took(), ["turn false"]);
        tally.check("the knob waits on OFF for the adapter, turning all along", [knob.turning, knob.value, h.flips], [true, 180, 0]);
        scene.btOn = false;
        tally.check("the adapter follows: the knob rests on OFF", [knob.turning, knob.value], [false, 180]);

        // Off: turned back to ON, counter-clockwise from the bottom by the right
        mouse.mousePress(scene, at(180).x, at(180).y);
        turn(180, 0);
        tally.check("off: from OFF back round to ON is armed", [knob.armed, knob.value], [true, 0]);
        mouse.mouseRelease(scene, at(0).x, at(0).y);
        tally.check("the release turns Bluetooth on", took().filter(e => e.startsWith("turn")), ["turn true"]);
        scene.btOn = true;

        // To OFF and back to 150 before the release: nothing, and it springs back
        mouse.mousePress(scene, at(90).x, at(90).y);
        turn(90, 270);
        tally.check("armed on OFF", knob.armed, true);
        turn(270, 240);
        took();
        h.flips = 0;
        mouse.mouseRelease(scene, at(240).x, at(240).y);
        tally.check("turned back off OFF: let go, nothing, and it springs back at once", [took(), knob.turning, h.flips], [[], true, 0]);
        mouse.wait(400);
        tally.check("...and the knob is back on ON", [knob.turning, knob.value], [false, 0]);

        // BlueZ refuses: the knob waits, then springs back
        mouse.mousePress(scene, at(0).x, at(0).y);
        turn(0, 180);
        mouse.mouseRelease(scene, at(180).x, at(180).y);
        tally.check("refused: asked once", took().filter(e => e.startsWith("turn")), ["turn false"]);
        mouse.wait(3500);
        tally.check("refused: back on ON after 3 s", [knob.turning, knob.value], [false, 0]);

        // Off the band: the press is for what lies below
        mouse.mousePress(scene, 200, 150);
        mouse.mouseRelease(scene, 200, 150);
        mouse.mousePress(scene, 200, 50);
        mouse.mouseRelease(scene, 200, 50);
        tally.check("presses off the ring go below", took(), ["press below", "press below"]);

        // The wheel never turns it
        mouse.mouseWheel(scene, at(90).x, at(90).y, 0, -120);
        tally.check("the wheel goes below and turns nothing", [took(), knob.value, knob.turning], [["wheel below"], 0, false]);

        // The hover shows the dial and is not taken from below
        mouse.mouseMove(scene, at(45).x, at(45).y);
        tally.check("hovering the ring shows the dial, and the hover goes below too", [knob.hovered, !!knob.children.find(c => "sourceComponent" in c).item, below.containsMouse], [true, true, true]);
        mouse.mouseMove(scene, 200, 150);
        tally.check("off the ring, the dial goes", [knob.hovered, knob.children.find(c => "sourceComponent" in c).item], [false, null]);

        // A group plays: the ring is its volume gauge
        scene.centre.shown = true;
        mouse.mousePress(scene, at(0).x, at(0).y);
        turn(0, 60);
        mouse.mouseRelease(scene, at(60).x, at(60).y);
        tally.check("Listen together: the press goes below, nothing turns", [took(), knob.value], [["press below"], 0]);
        scene.centre.shown = false;

        // The two-finger twist goes the same way
        knob.begin();
        for (let i = 0; i < 9; i++)
            knob.twistBy(20);
        tally.check("a twist to OFF arms it", [knob.armed, ticks(took())], [true, 6]);
        knob.release();
        tally.check("its end turns Bluetooth off", took(), ["turn false"]);
        scene.btOn = false;
        knob.begin();
        knob.twistBy(-40);
        knob.release();
        tally.check("a short twist back: nothing", took().filter(e => e.startsWith("turn")), []);
        scene.btOn = true;

        // Reduce motion: no spring, it snaps back
        scene.motion = false;
        mouse.mousePress(scene, at(0).x, at(0).y);
        turn(0, 90);
        mouse.mouseRelease(scene, at(90).x, at(90).y);
        tally.check("Reduce motion: let go early, it is back at once", [knob.turning, knob.value], [false, 0]);

        tally.finish();
    }
    Component.onCompleted: Qt.callLater(run)
}
