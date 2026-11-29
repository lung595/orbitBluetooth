import QtQuick
import qs.Services
import "Favourites.js" as Favourites

// Orbit's half of the card's star (the other half is BlueZ Trusted, which only
// lets a device connect to this PC): when Bluetooth turns on, and when the
// shell starts with it on, Orbit asks BlueZ to connect each favourite. A
// favourite that shows up later in the same on-period (paired meanwhile, its
// adapter back) is asked once too. In the daemon, so one surface asks, not
// every open view.
// Never fights the user: each device gets one try per on-period, at the first
// time it is seen, and no retry. One single-shot wait after power-on, nothing
// at rest.
// shortcut: what was tried lives in memory, so a shell restart connects again
// a favourite the user had disconnected; keep it per boot if anyone minds.
// shortcut: without an RSSI Orbit cannot tell a paired device came into
// range; a favourite switched on later reconnects by itself through Trusted,
// most headsets do. Watch discovery if one does not.
Item {
    id: fav

    // Inputs, bound to DMS by default (the test sets its own)
    property bool bluetoothOn: BluetoothService.enabled
    property var devices: BluetoothService.devices?.values ?? []
    // Prefs.favouriteDevices
    property var favourites: ({})
    property var connectDevice: d => BluetoothService.connectDeviceWithTrust(d)

    // Addresses seen during this on-period: each is asked at most once
    property var _seen: ({})

    // BlueZ needs a moment after powering on before a connect succeeds
    Timer {
        id: settle
        interval: 2000
        onTriggered: fav._sweep()
    }

    onBluetoothOnChanged: {
        _seen = {};
        if (bluetoothOn)
            settle.restart();
        else
            settle.stop();
    }
    Component.onCompleted: {
        if (bluetoothOn)
            settle.restart();
    }
    onDevicesChanged: {
        if (bluetoothOn && !settle.running)
            _sweep();
    }

    function _sweep() {
        if (!bluetoothOn)
            return;
        for (const d of devices) {
            if (!d?.address || _seen[d.address])
                continue;
            _seen[d.address] = true;
            if (Favourites.wanted(d, favourites))
                connectDevice(d);
        }
    }
}
