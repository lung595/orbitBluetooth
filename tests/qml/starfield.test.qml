import QtQuick
import "components/scene"

// Test of the starfield's Canvas: painted once, then again when the color it
// draws with changes (tint), and not for nothing; tint2 only tints the
// nebulae, which are gradient fills and need no paint. Run with tests/qml/run.sh.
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
    // A nebula in the second tint (Sky.nebulae)
    readonly property var nebula: {
        for (const child of stars.children)
            if ("tone" in child && child.modelData[3] === 2)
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
            tally.check("a new tint2 needs no paint", h.paints, 0);
            tally.check("a new tint2 tints the nebula", h.nebula ? Qt.colorEqual(h.nebula.tone, "#00ff00") : "no nebula", true);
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
