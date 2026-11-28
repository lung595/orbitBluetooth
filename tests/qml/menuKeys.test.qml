import QtQuick
import "components/scene"

// Test of OrbitMenu's keys: the menu takes the keyboard when it opens; Up and
// Down move one highlight along the entries and stop at the ends; Return or
// Space choose the highlighted entry (Forget still asks for a second one), and
// the pointer moves the same highlight. Made-up scene and address. Run with
// tests/qml/run.sh.
Item {
    id: h
    width: 400
    height: 300

    property var calls: []
    Item {
        id: fakeScene
        anchors.fill: parent
        readonly property bool motion: false
        readonly property var ancService: null
        readonly property var together: QtObject {
            function isMember(a) {
                return false;
            }
            function canGroup(b) {
                return false;
            }
            function members() {
                return [];
            }
        }
        function ancWatch(a, on) {
        }
        function ancFor(a) {
            return null;
        }
        function startDisconnect(b) {
            h.calls = h.calls.concat(["disconnect"]);
        }
        function hideBody(b) {
            h.calls = h.calls.concat(["hide"]);
        }
    }
    readonly property var body: ({
            "address": "00:00:00:00:00:01",
            "ancCapable": false,
            "device": {},
            "connected": true,
            "phase": "connected",
            "paired": true
        })
    OrbitMenu {
        id: menu
        scene: fakeScene
    }

    Tally {
        id: tally
    }
    function ids() {
        return menu.entries.map(e => e.id);
    }
    function keys(list) {
        return list.map(k => menu.press(k));
    }
    // The rows as drawn, for the highlight (the entries' delegates)
    function rows() {
        const out = [];
        const walk = item => {
            for (const c of item.children) {
                if (c.modelData !== undefined && c.index !== undefined)
                    out.push(c);
                walk(c);
            }
        };
        walk(menu);
        return out;
    }

    readonly property var steps: [
        () => {
            menu.popup(body, Qt.point(10, 10));
            tally.check("the entries of a connected, paired device", ids(), ["disconnect", "hide", "forget"]);
            tally.check("nothing is highlighted as it opens", menu.current, -1);
        },
        () => {
            const panel = rows()[0].parent.parent;
            tally.check("it takes the keyboard as it opens", panel.activeFocus, true);
            tally.check("Down starts at the first entry, then moves", [keys([Qt.Key_Down]), menu.current, keys([Qt.Key_Down]), menu.current], [[true], 0, [true], 1]);
            tally.check("the highlighted row is drawn lit, the others are not", rows().map(r => r.color.a > 0), [false, true, false]);
            tally.check("never past the last", [keys([Qt.Key_Down, Qt.Key_Down, Qt.Key_Down]), menu.current], [[true, true, true], 2]);
            tally.check("nor before the first", [keys([Qt.Key_Up, Qt.Key_Up, Qt.Key_Up]), menu.current], [[true, true, true], 0]);
            tally.check("a key that is not the menu's is left to others", menu.press(Qt.Key_A), false);
            keys([Qt.Key_Down, Qt.Key_Down, Qt.Key_Space]);
            tally.check("Space on Forget only arms it, the menu stays", [menu.confirmForget, menu.open, calls], [true, true, []]);
            keys([Qt.Key_Up, Qt.Key_Return]);
            tally.check("Return chooses the highlighted entry and closes the menu", [calls, menu.open], [["hide"], false]);
            tally.check("the keyboard goes back to the scene", fakeScene.activeFocus, true);
        },
        () => {
            calls = [];
            menu.popup(body, Qt.point(10, 10));
            tally.check("reopened: no highlight left from before", menu.current, -1);
            tally.check("from none, Up starts at the last entry", [keys([Qt.Key_Up]), menu.current], [[true], 2]);
            rows()[0].children.find(c => c.cursorShape !== undefined).entered();
            tally.check("the pointer moves the same highlight", menu.current, 0);
            tally.check("Return with it: Disconnect", [keys([Qt.Key_Return]), calls], [[true], ["disconnect"]]);
        }
    ]
    property int at: 0
    Timer {
        id: clock
        interval: 50
        onTriggered: h.next()
    }
    function next() {
        if (at >= steps.length) {
            tally.finish();
            return;
        }
        steps[at++]();
        clock.start();
    }
    Component.onCompleted: clock.start()
}
