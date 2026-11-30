import QtQuick
import qs.Common
import "DeviceCatalog.js" as Catalog
import "MiniOrbit.js" as MiniOrbit

// The mini-orbit's moves (MiniOrbit.js), shared by the bar pill (PillOrbit)
// and the desktop widget's watch face (WatchOrbit), which draw the glyphs as
// children of it. Nothing runs at rest: a change moves the glyphs with a
// 33 ms Timer for two seconds, then it stops. Not a QML animation: a running
// one redraws every shell window at the screen's rate. With Reduce motion a
// change is instant.
Item {
    id: mini

    property var devices: []        // connected and not hidden, in the bar's order
    property var overrides: ({})
    property bool bluetoothOn: true

    readonly property var shown: bluetoothOn ? devices.slice(0, MiniOrbit.MAX) : []
    // A string, so a fresh list of the same devices is no change
    readonly property string keys: shown.map(d => d.address).join("\n")
    // The moves under way (MiniOrbit.plan) and how far along they are, eased
    property var glyphs: []
    property real e: 1
    property real phase: -MiniOrbit.TURN
    property double started: 0
    readonly property alias moving: tick.running

    onKeysChanged: replan(true)
    // Bluetooth may go off after its devices have dropped: those still leaving sink instead
    onBluetoothOnChanged: replan(true)
    // Where the glyphs are when the orbit appears: no move
    Component.onCompleted: replan(false)

    function replan(move) {
        const kinds = {};
        for (const p of glyphs)
            kinds[p.key] = p.kind;
        for (const d of shown)
            kinds[d.address] = Catalog.resolve(d, overrides);
        const plan = MiniOrbit.plan(glyphs, e, keys ? keys.split("\n") : [], phase, bluetoothOn);
        phase = plan.phase;
        if (move && !SettingsData.reduceMotion) {
            started = Date.now();
            e = 0;
            glyphs = plan.glyphs.map(p => Object.assign(p, {
                    "kind": kinds[p.key]
                }));
            tick.start();
        } else {
            tick.stop();
            e = 1;
            glyphs = plan.glyphs.filter(p => !p.gone).map(p => Object.assign(p, {
                    "kind": kinds[p.key]
                }));
        }
    }

    Timer {
        id: tick
        interval: 33
        repeat: true
        onTriggered: {
            const t = (Date.now() - mini.started) / MiniOrbit.SPAN;
            if (t < 1) {
                mini.e = MiniOrbit.ease(t);
                return;
            }
            stop();
            mini.e = 1;
            if (mini.glyphs.some(p => p.gone))
                mini.glyphs = mini.glyphs.filter(p => !p.gone);
        }
    }
}
