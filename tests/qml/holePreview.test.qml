import QtQuick
import QtTest
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the black hole's label and hover preview (BlackHole): "Hidden · N"
// shows even with the names off, and the icons of what it holds orbit in its
// disk only while the pointer is on it and only when it holds something (six
// at most). The real scene, with a real pointer. Run with tests/qml/run.sh.
Item {
    id: h
    width: 500
    height: 314

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    // Only for its pointer events: with no test function it would quit first
    TestCase {
        id: mouse
        name: "holePreview"
        when: false
    }
    Tally {
        id: tally
    }

    function holeOf(item) {
        for (const child of item.children) {
            if ("spin" in child && "feed" in child && "label" in child)
                return child;
            const found = holeOf(child);
            if (found)
                return found;
        }
        return null;
    }
    // The icons the hover shows: the glyphs inside the hole
    function glyphs(item) {
        let n = 0;
        for (const child of item.children)
            n += ("kind" in child && "stroke" in child && child.visible ? 1 : 0) + glyphs(child);
        return n;
    }
    function hover(hole) {
        mouse.mouseMove(hole, hole.width / 2, hole.height / 2);
    }
    function away() {
        mouse.mouseMove(scene, 4, 4);
    }

    Component.onCompleted: {
        SettingsData.reduceMotion = true;
        PluginService.globalVars = State.globals("orbit", Date.now());
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: {
            scene.prefs._data = ({
                    "showLabels": false
                });
            const hole = h.holeOf(scene);
            tally.check("the black hole is there", hole !== null && hole.visible, true);
            tally.check("names off: its label still shows", [scene.prefs.showLabels, hole.label.visible, hole.label.text], [false, true, "Hidden"]);
            h.hover(hole);
            tally.check("empty: hovering it shows no icon", [hole.hovered, h.glyphs(hole)], [true, 0]);
            h.away();

            const store = {};
            for (let i = 1; i <= 8; i++)
                store["AA:BB:CC:DD:EE:0" + i] = "Speaker " + i;
            scene.prefs.hiddenDevices = store;
            tally.check("holding eight: the label counts them", hole.label.text, "Hidden · 8");
            tally.check("not hovered: no icon", h.glyphs(hole), 0);
            h.hover(hole);
            tally.check("hovered: six icons orbit in its disk", h.glyphs(hole), 6);
            h.away();
            tally.check("the pointer leaves: they go", [hole.hovered, h.glyphs(hole)], [false, 0]);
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
