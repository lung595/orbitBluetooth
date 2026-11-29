import QtQuick
import "../device/DeviceCatalog.js" as Catalog
import "Orbit.js" as Orbit

// The devices the orbit shows, one model entry per body: BlueZ's list (plus
// the previews' fake devices) picked by Orbit.pick, then diffed in so the
// existing bodies keep their physics state. A device that goes away keeps
// its entry, marked as leaving, until its body has faded out.
Item {
    id: devices
    required property var scene
    readonly property alias model: bodyModel
    // address -> device for every body, leaving ones included
    property var deviceMap: ({})
    property bool anyConnected: false
    // The paired devices BlueZ knows, on or off: their ghosts stand in for
    // them while Bluetooth is off (OffGhosts)
    property var known: []
    // Picked devices that are neither connected nor paired (Orbit.found)
    property int found: 0
    // Orbit.signature of the devices picked at the last refresh
    property string _listedAs: "\u0000"

    // The devices just picked, best first
    signal listed(var list)

    ListModel {
        id: bodyModel
    }

    function refresh() {
        const s = devices.scene;
        const a = s.adapter;
        const all = (s.previewOnly ? [] : (a?.devices?.values ?? [])).concat(s.previewDevices);
        const list = Orbit.pick(all, {
            "isHidden": address => s.prefs.isHidden(address),
            "isUnnamed": Catalog.isUnnamed,
            "showUnnamed": s.prefs.showUnnamed,
            "maxDevices": s.prefs.maxDevices
        });
        const shown = {};
        if (s.btOn) {
            for (const d of list)
                shown[d.address] = d;
        }
        anyConnected = s.btOn && list.some(d => d.connected);

        const entries = [];
        for (let i = 0; i < bodyModel.count; i++) {
            const e = bodyModel.get(i);
            entries.push({
                "address": e.address,
                "leaving": e.leaving
            });
        }
        const next = Orbit.plan(entries, shown, deviceMap);
        // The slow poll below finds nothing new most of the time: then no new
        // map (every body's `device` binding would run again), no offer
        // check and no wake, which restarted the settle loop every 1.5 s
        if (Orbit.idle(next, deviceMap, list, _listedAs))
            return;
        _listedAs = Orbit.signature(list);
        known = list.filter(d => d.paired || d.bonded);
        for (const [i, leaving] of next.marks)
            bodyModel.setProperty(i, "leaving", leaving);
        for (const address of next.added)
            bodyModel.append({
                "address": address,
                "leaving": false
            });
        deviceMap = next.devices;
        found = s.btOn ? Orbit.found(list) : 0;
        listed(list);
        s.wake();
    }

    // A leaving body has faded out: its entry can go
    function finalizeRemoval(address) {
        for (let i = 0; i < bodyModel.count; i++) {
            const e = bodyModel.get(i);
            if (e.address === address && e.leaving) {
                if (devices.scene.focusBody && devices.scene.focusBody.address === address)
                    devices.scene.clearFocus();
                bodyModel.remove(i);
                return;
            }
        }
    }

    Connections {
        target: devices.scene.adapter?.devices ?? null
        function onValuesChanged() {
            devices.refresh();
            Qt.callLater(devices.scene.ancSyncViews);
        }
    }
    Connections {
        target: devices.scene.prefs
        function onShowUnnamedChanged() {
            devices.refresh();
        }
        function onMaxDevicesChanged() {
            devices.refresh();
        }
        function onHiddenDevicesChanged() {
            devices.refresh();
        }
    }

    // Membership/RSSI changes are not all signalled by the model; a slow poll
    // while someone is looking (or discovery runs) catches the stragglers.
    Timer {
        interval: 1500
        repeat: true
        running: devices.scene.active && devices.scene.btOn && (devices.scene.looking || devices.scene.discovering)
        onTriggered: {
            devices.refresh();
            devices.scene.ancSyncViews();
        }
    }
}
