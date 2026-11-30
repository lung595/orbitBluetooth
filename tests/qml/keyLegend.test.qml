import QtQuick
import "components/scene"

// Test of the keys' line at the bottom left (KeyLegend): shown on the opaque
// sky, on glass only while the widget is in use, out of the way of a card, a
// drag, the hint and a note; ? (helpOpen) unfolds it into the keys and
// gestures card, which a click folds again. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 400

    // Only what the legend reads of the scene
    QtObject {
        id: fake
        property real width: h.width
        property bool listMode: false
        property bool glass: false
        property bool interacting: false
        property bool cardOpen: false
        property var dragBody: null
        property var note: null
        property bool helpOpen: false
        property bool motion: false
        readonly property NightColors night: NightColors {}
    }

    KeyLegend {
        id: legend
        scene: fake
    }

    Tally {
        id: tally
    }

    Component.onCompleted: {
        tally.check("the line shows at rest, folded", [legend.shown, legend.open], [true, false]);
        tally.check("wide enough, it names every key", legend.narrow, false);
        fake.glass = true;
        tally.check("on glass, hidden while the widget is not in use", legend.shown, false);
        fake.interacting = true;
        tally.check("on glass, shown while it is in use", legend.shown, true);
        fake.note = {
            "title": "x",
            "hint": "y"
        };
        tally.check("a note takes the bottom edge", legend.shown, false);
        legend.quiet = true;
        fake.note = null;
        tally.check("so does the hint", legend.shown, false);
        fake.helpOpen = true;
        tally.check("? unfolds it, over the hint", [legend.shown, legend.open], [true, true]);
        fake.dragBody = ({});
        tally.check("a carried device folds it away", legend.shown, false);
        fake.dragBody = null;
        legend.children[legend.children.length - 1].clicked(null);
        tally.check("a click folds it", fake.helpOpen, false);
        fake.width = 300;
        tally.check("narrow, only the way in", legend.narrow, true);
        tally.finish();
    }
}
