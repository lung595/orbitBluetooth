import QtQuick
import "components/scene"
import "components/common"

// Test that a note replacing a shown one stays its own 5 s. The dismiss timer
// kept running across the swap, so note B, set 4 s into note A, went away
// after 1 s, before it could be read. A pointed-at note still waits. A
// note's Retry runs its action and takes the note away.
// Run with tests/qml/run.sh.
Item {
    id: h
    width: 440
    height: 300

    // Only what the note reads of the scene
    QtObject {
        id: fake
        property var note: null
        property bool motion: false
        readonly property NightColors night: NightColors {}
    }

    OrbitNote {
        id: note
        scene: fake
    }

    Tally {
        id: tally
    }

    Component.onCompleted: fake.note = {
        "title": "A",
        "hint": "first",
        "anchor": ""
    }

    // Seconds since the start: what to check, or do, then
    property var steps: [[4, () => {
                tally.check("note A still shown at 4 s", fake.note.title, "A");
                fake.note = {
                    "title": "B",
                    "hint": "second",
                    "anchor": ""
                };
            }], [8.5, () => tally.check("note B still shown at 8.5 s", fake.note?.title, "B")], [9.6, () => {
                tally.check("note B gone at about 9 s", fake.note, null);
                tally.check("its words stay for the fade", note.last.title, "B");
                // A note with a button: a click runs it and the note goes
                let ran = 0;
                fake.note = {
                    "title": "C",
                    "hint": "third",
                    "anchor": "",
                    "action": {
                        "label": "Retry",
                        "run": () => ran++
                    }
                };
                note.act();
                tally.check("Retry runs once and the note goes", [ran, fake.note], [1, null]);
                tally.finish();
            }]]
    property int i: 0
    property double t0: Date.now()
    Timer {
        interval: 50
        repeat: true
        running: true
        onTriggered: {
            if ((Date.now() - h.t0) / 1000 >= h.steps[h.i][0])
                h.steps[h.i++][1]();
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
