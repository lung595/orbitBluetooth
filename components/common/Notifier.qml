import QtQuick
import Quickshell
import "Notify.js" as Notify
import "../device/DeviceCatalog.js" as Catalog

// Orbit's system notifications: a device connected or disconnected, and the
// low-battery warning (BatteryWatch decides when). Only the daemon creates
// it, so each event is told once whatever surfaces are open. Every one is
// silent. Connection notices skip Do not disturb, hidden devices, the
// devices already connected when Orbit starts, a flapping link (told once it
// settles, and only if it ended in another state) and the wave of
// disconnects when Bluetooth is turned off. One single-shot timer, only
// while a change waits to settle.
Item {
    id: root

    // Prefs: notifyConnections, the hidden list, the kind overrides
    required property var prefs
    property bool dnd: false
    property bool adapterOn: true
    // Runs a command; the tests pass a stand-in that records it
    property var send: argv => Quickshell.execDetached(argv)

    // When Orbit started (the tests move it back to skip the first seconds)
    property real _born: Date.now()
    // address -> { connected, name, kind } waiting for the links to settle
    property var _pending: ({})
    // address -> the state last told, or found when Orbit started
    property var _told: ({})

    function linked(device, connected, initial) {
        const addr = device?.address;
        if (!addr)
            return;
        if (initial || Date.now() - _born < Notify.STARTUP_MS) {
            _told[addr] = connected;
            delete _pending[addr];
            return;
        }
        // Name and kind now: the device may be gone when the timer fires
        _pending[addr] = {
            "connected": connected,
            "name": Catalog.deviceName(device),
            "kind": Catalog.resolve(device, prefs.glyphOverrides)
        };
        settle.restart();
    }

    function lowBattery(device, percent) {
        if (device?.address && !prefs.isHidden(device.address))
            send(Notify.lowBattery(Catalog.deviceName(device), percent));
    }

    function _flush() {
        const pending = _pending;
        _pending = {};
        for (const addr of Object.keys(pending)) {
            const p = pending[addr];
            const was = _told[addr];
            _told[addr] = p.connected;
            if (was === p.connected || !prefs.notifyConnections || dnd || prefs.isHidden(addr))
                continue;
            // Bluetooth turned off: every device leaves at once, the user knows why
            if (!p.connected && !adapterOn)
                continue;
            send(Notify.connection(p.name, p.kind, p.connected));
        }
    }

    Timer {
        id: settle
        interval: Notify.SETTLE_MS
        onTriggered: root._flush()
    }
}
