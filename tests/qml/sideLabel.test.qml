import QtQuick
import "components/volume"

// Test of the name under a side number of the scope (PolarReadouts): a
// long name stays on one line and is cut short, so the big percentage
// above it does not move up. Run with tests/qml/run.sh.
Item {
    id: h
    width: 460
    height: 176

    PolarScope {
        id: scope
        anchors.fill: parent
        deviceLevel: 0.6
        pcLevel: 0.4
        numbers: true
        deviceLabel: "Living room speaker by the window"
    }

    Tally {
        id: tally
    }
    function find(item, text) {
        if (item.text === text)
            return item;
        for (const c of item.children) {
            const f = find(c, text);
            if (f)
                return f;
        }
        return null;
    }
    Timer {
        interval: 200
        running: true
        onTriggered: {
            tally.check("the numbers sit beside the half circles", scope.sideNumbers, true);
            const label = h.find(scope, scope.deviceLabel);
            tally.check("the long name is shown", label !== null, true);
            tally.check("it stays on one line", label.lineCount, 1);
            tally.check("it is cut short", label.truncated, true);
            tally.finish();
        }
    }
}
