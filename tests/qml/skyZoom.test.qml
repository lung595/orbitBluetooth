import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the wheel over the whole scene (SkyZoom): on the sky it zooms the
// planets and the core and keeps the event; over a group member, over the
// gauge around the source and while a card is open it lets the event through
// to their volume. A zoom that drifts over a member keeps zooming, and closing
// the view puts the zoom back to 1. Made-up wheel events, called on the
// handler. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    readonly property string headset: "02:00:00:00:10:06"
    readonly property string mouse: "D4:1A:88:10:5B:77"

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 2)
        audioRoute: route
    }
    Tally {
        id: tally
    }
    readonly property var sky: scene.children.find(c => "_gesture" in c)
    // One notch up at (x, y), a new gesture unless `held`: was it kept, and the zoom after it
    function wheel(x, y, held) {
        if (!held)
            sky._gesture = null;
        const w = {
            "x": x,
            "y": y,
            "angleDelta": {
                "y": 120
            },
            "accepted": true
        };
        sky.handle(w);
        return [w.accepted, Math.round(scene.zoom * 100) / 100];
    }

    readonly property var steps: [
        {
            "then": 3000,
            "run": () => {
                SettingsData.reduceMotion = true;
                route.sharing = [h.headset, "02:00:00:00:20:01"];
            }
        },
        {
            "then": 100,
            "run": () => {
                tally.check("the group holds the centre", scene.centre.shown, true);
                const size = scene.bodySize, core = scene.coreSize;
                tally.check("the sky: zoomed in, the event kept", h.wheel(8, 8), [true, 1.1]);
                tally.check("the planets and the core grow with it", [Math.abs(scene.bodySize / size - 1.1) < 0.05, Math.abs(scene.coreSize / core - 1.1) < 0.05], [true, true]);
                const src = scene.centre.bodyOf(h.headset);
                tally.check("the same gesture over a member keeps zooming", h.wheel(src.px, src.py, true), [true, 1.21]);
                tally.check("a new gesture over a member: its volume, no zoom", h.wheel(src.px, src.py), [false, 1.21]);
                const ring = scene.world.ring.item;
                const p = ring.mapToItem(scene, ring.width / 2 + ring.radius, ring.height / 2);
                tally.check("over the gauge: its volume, no zoom", h.wheel(p.x, p.y), [false, 1.21]);
                scene.focusBody = scene.centre.bodyOf(h.mouse);
                tally.check("a card open: the card's wheel, no zoom", h.wheel(8, 8), [false, 1.21]);
                scene.focusBody = null;
                for (let i = 0; i < 6; i++)
                    h.wheel(8, 8, i > 0);
                tally.check("the zoom stops at 1.5", scene.zoom, 1.5);
                scene.active = false;
                tally.check("closed: the zoom is back to 1", scene.zoom, 1);
            }
        }
    ]
    property int step: 0
    Timer {
        interval: 20000
        running: true
        onTriggered: {
            print("FAIL timed out at step " + h.step);
            Qt.exit(1);
        }
    }
    Timer {
        id: clock
        onTriggered: h.next()
    }
    function next() {
        if (step >= steps.length) {
            tally.finish();
            return;
        }
        const s = steps[step++];
        s.run();
        clock.interval = s.then;
        clock.start();
    }
    Component.onCompleted: {
        PluginService.globalVars = State.globals("orbit", Date.now());
        Qt.callLater(next);
    }
}
