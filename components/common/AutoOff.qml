import QtQuick
import qs.Services

// "Turn Bluetooth off when unused": the adapter is powered off after
// `minutes` on with nothing connected, to save the laptop's battery (the
// radio keeps listening for devices while it is on). In the daemon, so one
// surface decides, not every open view.
// Event-driven: every input is a property BlueZ already pushes through
// Quickshell, so there is no poll, only one single-shot timer while idle.
// Never fights the user: a scan, a pairing or a connection in progress holds
// the countdown back (it starts again from zero when they end), turning
// Bluetooth back on starts a fresh countdown, and Orbit never turns it on.
Item {
    id: off

    // Prefs.autoOff / Prefs.autoOffMinutes
    property bool active: false
    property int minutes: 5
    // Inputs, bound to DMS by default (the test sets its own)
    property bool bluetoothOn: BluetoothService.enabled
    property bool connected: BluetoothService.connected
    // connecting covers a pairing too (BluetoothService.connecting)
    property bool busy: BluetoothService.discovering || BluetoothService.connecting
    property var turnOff: () => BluetoothService.setBluetoothEnabled(false)
    // One minute; the test shortens it
    property int minuteMs: 60000

    readonly property bool idle: active && bluetoothOn && !connected && !busy
    readonly property alias counting: countdown.running

    onIdleChanged: idle ? countdown.restart() : countdown.stop()
    Component.onCompleted: {
        if (idle)
            countdown.restart();
    }
    // A new delay applies from now, not from when the countdown began
    onMinutesChanged: {
        if (countdown.running)
            countdown.restart();
    }

    Timer {
        id: countdown
        interval: Math.max(1, off.minutes) * off.minuteMs
        onTriggered: off.turnOff()
    }
}
