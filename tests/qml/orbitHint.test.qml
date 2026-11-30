import QtQuick
import "components/scene"

// Test of the hint under the orbit: its longest line (a connected device
// dragged while it could join a group) stays inside the desktop widget's
// default width (440) and wraps onto centred lines, instead of running past
// both edges. A short hint keeps its own width, and a hint that goes away
// fades out with its words still on. Run with tests/qml/run.sh.
Item {
    id: h
    width: 440
    height: 300

    // Only what the hint reads of the scene
    QtObject {
        id: fake
        property bool glass: false
        property real height: h.height
        property bool cardOpen: false
        property var dragBody: null
        property var togetherDrop: null
        property bool btOn: true
        property bool discovering: false
        property var together: ({
                "isMember": a => false,
                "candidates": b => [b]
            })
    }

    OrbitHint {
        id: hint
        scene: fake
        bodyCount: 2
    }

    Tally {
        id: tally
    }

    Component.onCompleted: {
        fake.dragBody = {
            "address": "02:00:00:00:10:06",
            "hideArmed": false,
            "phase": "",
            "connected": true,
            "armed": false
        };
        tally.check("the long hint is the one shown", hint.text.startsWith("Drop it on another device"), true);
        tally.check("it is wider than the widget unwrapped", hint.implicitWidth > h.width - 96, true);
        tally.check("it stays inside the widget, centred", [hint.x >= 0, hint.x + hint.width <= h.width, Math.abs(hint.x + hint.width / 2 - h.width / 2) < 1], [true, true, true]);
        tally.check("it wraps onto centred lines", [hint.lineCount > 1, hint.horizontalAlignment === Text.AlignHCenter], [true, true]);
        fake.dragBody = null;
        hint.bodyCount = 0;
        tally.check("a short hint keeps its own width", [hint.text, hint.width === hint.implicitWidth, hint.lineCount], ["Click the center to scan", true, 1]);
        hint.bodyCount = 2;
        tally.check("a hint that goes away keeps its words while it fades", [hint.text, hint.opacity < 0.6], ["Click the center to scan", true]);
        tally.finish();
    }
}
