import QtQuick
import QtTest
import "components/device"
import "components/scene"

// Escape during a drag (OrbitDrag.cancel, BodyPointer): the device armed to
// connect goes back to its place and nothing happens, no connect, no
// disconnect, no hide; the drag's state is cleared; the release of that press
// is no click, and moving on does not pick the device up again. Real mouse
// events (QtTest) on the real pointer, with stand-in scenes that only count
// what is asked of them. Run with tests/qml/run.sh.
Item {
    id: h
    width: 300
    height: 300

    property var log: []
    // The pointer's scene: the drag itself is OrbitDrag's, tested below
    Item {
        id: scene
        property bool cardOpen: false
        property var night: ({
                "primary": "#88aaff"
            })
        property var world: world
        function openMenu(b, point) {
            h.log.push("menu");
        }
        function focusOn(b) {
            h.log.push("focus");
        }
        function beginDrag(b, p) {
            h.log.push("drag");
            b.dragging = true;
        }
        function updateDrag(p) {
        }
        function endDrag() {
            h.log.push("drop");
            body.dragging = false;
        }
        function wake() {
        }
        Item {
            id: world
        }
        BodyPointer {
            id: pointer
            body: body
        }
    }
    QtObject {
        id: body
        property var scene: scene
        property bool leaving: false
        property bool swallowing: false
        property bool dragging: false
        property bool armed: false
        property bool hideArmed: false
        property real diameter: 80
        property real baseScale: 1
    }

    // OrbitDrag's scene: the outcomes it may ask for
    Item {
        id: dragScene
        property var dragBody: null
        property real dragX: 0
        property real dragY: 0
        property real holeFeed: 0
        property var togetherDrop: null
        readonly property var together: QtObject {
            function isMember(a) {
                return false;
            }
        }
        function startConnect(b) {
            h.log.push("connect");
        }
        function startDisconnect(b) {
            h.log.push("disconnect");
        }
        function hideBody(b) {
            h.log.push("hide");
        }
        function wake() {
        }
    }
    OrbitDrag {
        id: drag
        scene: dragScene
    }
    QtObject {
        id: free
        property bool dragging: false
        property bool armed: false
        property bool hideArmed: false
        property bool connected: false
        property string phase: ""
    }

    TestCase {
        id: mouse
        name: "dragCancel"
        when: false
    }
    Tally {
        id: tally
    }
    function took() {
        const l = h.log;
        h.log = [];
        return l;
    }
    function run() {
        // A device carried toward the center, armed to connect, then Escape
        drag.begin(free, Qt.point(10, 10));
        free.armed = true;
        dragScene.holeFeed = 0.4;
        drag.cancel();
        tally.check("Escape: no connect, no disconnect, no hide", took(), []);
        tally.check("the drag's state is cleared", [dragScene.dragBody, free.dragging, free.armed, dragScene.holeFeed], [null, false, false, 0]);
        // Counter-proof: let go armed, it connects
        drag.begin(free, Qt.point(10, 10));
        free.armed = true;
        drag.end();
        tally.check("let go armed: it connects", took(), ["connect"]);

        // The pointer: the press that was carried, then cancelled
        const c = pointer.width / 2;
        mouse.mousePress(pointer, c, c);
        mouse.mouseMove(pointer, c + 12, c);
        tally.check("moved past 5 px: the drag starts", took(), ["drag"]);
        body.dragging = false;
        mouse.mouseMove(pointer, c + 30, c);
        tally.check("after Escape, moving on picks nothing up again", took(), []);
        mouse.mouseRelease(pointer, c + 30, c);
        tally.check("its release is no click and no drop", took(), []);
        mouse.mouseClick(pointer, c, c);
        tally.check("the next click focuses again", took(), ["focus"]);
    }

    Timer {
        interval: 300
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
