import QtQuick
import QtQml
import Quickshell.Bluetooth
import "BatterySessions.js" as Sessions
import "../device/DeviceCatalog.js" as Catalog

// The daemon's battery history: DeviceLog's readings become discharge
// sessions (BatterySessions.feed), each finished one goes to the history
// file, and what the views show of it is published as "batteryHistory"
// (address -> { name, hours, usable, week }). It also decides the
// low-battery warning, once per discharge. Only the daemon creates it, so the
// file has one writer and one salt; the views read the published map.
// Event-driven, no timer. A device with no Battery1 or UPower level (earbuds
// whose level only the noise-control helper knows) gets no history.
Item {
    id: root

    // BatteryHistoryStore (a stand-in in the tests)
    required property var store
    // Percent of the warning, 0 when off (Prefs.lowBattery)
    property int threshold: Sessions.DEFAULT_THRESHOLD
    property bool dnd: false
    // Called with the name of a map and the new map
    property var publish: function (name, value) {}

    // The level of `device` reached the threshold while it drains
    signal low(var device, int percent)

    // address -> tracker of the open discharge; never bound, so edited in place
    property var _trackers: ({})
    // address -> low-battery alert. Kept across reconnects, so a link that
    // drops and comes back warns once.
    // shortcut: alerts live in memory, so a shell restart mid-discharge warns once more; persist them if that annoys
    property var _alerts: ({})
    // address -> { device, percent, charging }: the last reading of a
    // connected device, checked again when Do not disturb ends
    property var _last: ({})
    // What is published: devices with at least one stored session
    property var _history: ({})

    function reading(device, percent, charging) {
        const addr = device?.address;
        if (!addr)
            return;
        const out = Sessions.feed(_trackers[addr] || Sessions.newTracker(), {
            "at": Date.now(),
            "level": percent,
            "charging": charging
        });
        _trackers[addr] = out.tracker;
        if (out.ended) {
            store.recordSession(addr, out.ended);
            _refresh(device);
        }
        _last[addr] = {
            "device": device,
            "percent": percent,
            "charging": charging
        };
        _warn(addr);
    }

    // The device left: its discharge ends at its last reading
    function linked(device, connected) {
        const addr = device?.address;
        if (connected || !addr)
            return;
        delete _last[addr];
        const tracker = _trackers[addr];
        if (!tracker)
            return;
        delete _trackers[addr];
        const ended = Sessions.disconnect(tracker).ended;
        if (ended) {
            store.recordSession(addr, ended);
            _refresh(device);
        }
    }

    function _warn(addr) {
        const last = _last[addr];
        const out = Sessions.lowBattery(_alerts[addr] || Sessions.newAlert(), last.percent, last.charging, threshold, dnd);
        _alerts[addr] = out.alert;
        if (out.fire)
            low(last.device, last.percent);
    }

    // A warning held back by Do not disturb comes once it ends
    onDndChanged: {
        if (!dnd)
            for (const addr of Object.keys(_last))
                _warn(addr);
    }

    // Reads the device's sessions again and publishes the map when it changed
    function _refresh(device) {
        const addr = device.address;
        const sessions = store.sessionsOf(addr);
        if (!sessions.length && !(addr in _history))
            return;
        const next = Object.assign({}, _history);
        if (sessions.length)
            next[addr] = Object.assign({
                "name": Catalog.deviceName(device)
            }, Sessions.summary(sessions, Date.now()));
        else
            delete next[addr];
        _history = next;
        publish("batteryHistory", _history);
    }

    // Every known device once, so the settings chart also shows the ones not
    // connected since Orbit started. The file is read here, once.
    Instantiator {
        model: Bluetooth.devices

        delegate: QtObject {
            required property var modelData
            Component.onCompleted: if (modelData?.address)
                root._refresh(modelData)
        }
    }
}
