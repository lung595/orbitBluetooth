import QtQuick
import "components/noise"

// Test of AncPanel's level slider: the value beside the track keeps one width,
// so the track does not shrink under the pointer when the value gains a digit
// (9 to 10). Made-up scene and address. Run with tests/qml/run.sh.
Item {
    id: h
    width: 320
    height: 300

    Item {
        id: fakeScene
        readonly property bool motion: false
        property real ambient: 9
        readonly property var info: ({
                "status": "ready",
                "features": {
                    "modes": ["nc", "ambient", "off"],
                    "ambientMax": 10,
                    "levelMode": "ambient"
                },
                "state": {
                    "mode": "ambient",
                    "ambient": ambient
                }
            })
        function ancFor(a) {
            return info;
        }
        function ancWatch(a, on) {
        }
        function ancSend(a, k, v) {
        }
    }

    Component {
        id: panelMaker
        AncPanel {
            width: 300
        }
    }
    property var panel: null

    Tally {
        id: tally
    }

    function track() {
        const level = panel.children.find(c => c.dragValue !== undefined);
        return level.children.find(c => c.frac !== undefined);
    }
    property real at9: 0
    readonly property var steps: [
        () => {
            panel = panelMaker.createObject(h, {
                "scene": fakeScene,
                "address": ""
            });
            panel.address = "00:00:00:00:00:01";
        },
        () => {
            at9 = track().width;
            fakeScene.ambient = 10;
        },
        () => {
            tally.check("the track keeps its width from 9 to 10", track().width > 0 && track().width === at9, true);
            panel.destroy();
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
