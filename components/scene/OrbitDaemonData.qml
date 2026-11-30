import QtQuick
import qs.Services
import "../device/BeamStyle.js" as BeamStyle

// What the daemon publishes for the scene (connection times, battery logs,
// power readings) and the clock that keeps the
// elapsed times fresh. The scene hands these to the bodies and the cards
// through its own functions.
Item {
    id: daemon
    required property var scene

    readonly property var globals: PluginService.globalVars[scene.prefs.pluginId] || ({})
    property double now: Date.now()
    // The charging beam's style: what `beamStyle` (IPC) last asked for, kept in
    // memory only, else the saved setting
    readonly property string beamStyle: BeamStyle.parse(globals.beamStyle || scene.prefs.chargeBeamStyle)

    function sinceFor(address) {
        return globals.since?.[address] || 0;
    }
    function batteryLogFor(address) {
        return globals.batteryLog?.[address] || [];
    }
    function powerFor(address) {
        return globals.power?.[address] || null;
    }
    // Hours a full charge lasted in the device's past discharges, 0 until known
    function learnedLifeFor(address) {
        return globals.batteryHistory?.[address]?.hours || 0;
    }

    // Connection timers tick once per second, only while the scene is awake:
    // an idle desktop orbit stays frozen (zero frames) and catches up on wake.
    Timer {
        interval: 1000
        repeat: true
        running: daemon.scene.awake && daemon.scene.btOn && Object.keys(daemon.globals.since || {}).length > 0
        triggeredOnStart: true
        onTriggered: daemon.now = Date.now()
    }
    // Fresh clock on every daemon event (connection, battery sample), so the
    // charge estimates never use a stale time, even while the ticker sleeps.
    onGlobalsChanged: now = Date.now()
}
