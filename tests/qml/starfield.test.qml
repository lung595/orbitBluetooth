import QtQuick
import "components/scene"

// Test of the starfield's Canvas: painted once, then again when a color it
// draws with changes (tint or tint2), and not for nothing. Run with tests/qml/run.sh.
Item {
    id: h
    width: 400
    height: 300

    Starfield {
        id: stars
        anchors.fill: parent
        animate: false
        shootingStars: false
    }
    Tally {
        id: tally
    }

    // The Canvas inside the starfield, and its paints since the last reset
    readonly property var canvas: {
        for (const child of stars.children)
            if ("requestPaint" in child)
                return child;
        return null;
    }
    property int paints: 0
    Connections {
        target: h.canvas
        function onPainted() {
            h.paints++;
        }
    }

    readonly property var steps: [
        () => {
            tally.check("it is painted when made", h.paints >= 1, true);
            h.paints = 0;
        },
        () => {
            tally.check("nothing new, no paint", h.paints, 0);
            stars.tint = "#ff0000";
        },
        () => {
            tally.check("a new tint repaints it once", h.paints, 1);
            h.paints = 0;
            stars.tint2 = "#00ff00";
        },
        () => {
            tally.check("a new tint2 repaints it once", h.paints, 1);
        }
    ]
    property int step: 0
    Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            if (h.step >= h.steps.length) {
                stop();
                tally.finish();
                return;
            }
            h.steps[h.step++]();
        }
    }
}
