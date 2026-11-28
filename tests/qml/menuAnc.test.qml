import QtQuick
import "components/scene"

// Test of OrbitMenu and noise control (audit 2026-11): opening the menu on a
// headset with noise control takes a view of its mode; closing it gives the
// view back, and so does destroying the menu while it is open (the popout or
// the Control Center went away), so the helper does not keep running for
// nobody. Made-up scene and address. Run with tests/qml/run.sh.
Item {
    id: h
    width: 400
    height: 300

    property var calls: []
    QtObject {
        id: service
        function watch(address, on) {
            h.calls = h.calls.concat([address + (on ? "+" : "-")]);
        }
    }
    Item {
        id: fakeScene
        anchors.fill: parent
        readonly property bool motion: false
        readonly property var ancService: service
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
            service.watch(a, on);
        }
        // The modes arrive after the menu opened, as from the helper
        property var anc: null
        function ancFor(a) {
            return anc;
        }
    }
    readonly property var body: ({
            "address": "00:00:00:00:00:01",
            "ancCapable": true,
            "device": {},
            "connected": true,
            "phase": "connected",
            "paired": true
        })
    Component {
        id: menuMaker
        OrbitMenu {
            scene: fakeScene
        }
    }

    Tally {
        id: tally
    }

    property var menu: null
    readonly property var steps: [
        () => {
            menu = menuMaker.createObject(fakeScene);
            menu.popup(body, Qt.point(10, 10));
            menu.close();
            tally.check("open then close: the view is taken and given back", calls, ["00:00:00:00:00:01+", "00:00:00:00:00:01-"]);
            calls = [];
            menu.popup(body, Qt.point(10, 10));
            menu.destroy();
        },
        () => {
            tally.check("destroyed while open: the view is given back too", calls, ["00:00:00:00:00:01+", "00:00:00:00:00:01-"]);
            // Opened near the bottom, then the modes arrive: the menu stays inside the scene
            menu = menuMaker.createObject(fakeScene);
            menu.popup(body, Qt.point(10, 280));
            fakeScene.anc = {
                "features": {
                    "modes": ["nc", "ambient", "off"]
                }
            };
        },
        () => {
            const panel = menu.children.find(c => c.objectName === "menuPanel");
            tally.check("rows added after opening stay inside the scene", panel.y + panel.height <= fakeScene.height - 8 && panel.y >= 8, true);
            menu.close();
            menu.destroy();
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
