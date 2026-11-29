pragma Singleton
import QtQuick

QtObject {
    property var adapter: null
    property bool available: true
    property bool enabled: true
    property bool discovering: false
    // A made-up device that can answer (the live preview's) connects itself
    function connectDeviceWithTrust(d) {
        if (typeof d?.connect === "function")
            d.connect();
    }
    function pairDevice(d, cb) {
    }
    function setBluetoothEnabled(v) {
        enabled = v;
    }
    function toggleBluetooth() {
        enabled = !enabled;
    }
}
