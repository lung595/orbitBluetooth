import QtQuick
import qs.Services
import "../common/Guide.js" as Guide
import "OnOff.js" as OnOff

// Bluetooth's power, seen from the scene. turn() asks BlueZ to switch the
// adapter; follow() is told when the adapter really changed state, from here or
// from anywhere else (the bar, a shortcut, bluetoothctl), and starts the
// implosion (off) or the big bang (on). Each is a one-shot on the scene's
// effects clock: `t` runs from 0 to 1 while `busy`, the parts bind their own
// curve on it, and the physics keeps stepping until it is over. With Reduce
// motion, or while nobody sees the scene, nothing plays: the scene snaps.
// BlueZ can refuse (rfkill, airplane mode): then the state never changes, so
// nothing plays and nothing waits for it, and after 3 s a note says why. An
// adapter that comes or goes (a login, a reload, a dongle) is no switch either:
// its state loading or leaving snaps too.
Item {
    id: onOff
    required property var scene

    // "" | "implode" | "bang": the one-shot playing, if any
    readonly property string phase: busy ? _phase : ""
    // The last one started, and when, on the effects clock (s); it is over
    // once t reaches 1, so nothing has to clear it
    property string _phase: ""
    property real at: 0
    readonly property real t: _phase === "" ? 1 : OnOff.progress(scene.fxTime, at, OnOff.durationOf(_phase))
    readonly property bool busy: _phase !== "" && t < 1
    readonly property bool imploding: busy && phase === "implode"
    readonly property bool banging: busy && phase === "bang"
    // When the one-shot ends, on the effects clock (s): the scan waves wait for it
    readonly property real endsAt: at + OnOff.durationOf(_phase) / 1000
    // Each part's curve (OnOff.js), read in one place; at rest the on or off look
    readonly property real stars: OnOff.stars(phase, t, scene.btOn)
    readonly property real coreScale: OnOff.coreScale(phase, t)
    readonly property real cold: OnOff.cold(phase, t, scene.btOn)
    readonly property real flash: OnOff.flash(phase, t)
    readonly property real flashScale: OnOff.flashScale(phase, t)
    readonly property real ghosts: OnOff.ghosts(phase, t, scene.btOn)
    // Shown on a screen: the one-shot only plays where someone can see it, and
    // stops the moment the scene is hidden (its clock would stand still)
    readonly property bool seen: scene.active && scene.visible && scene.width > 0 && !scene.screenAsleep && !scene.covered

    onSeenChanged: if (!seen)
        _phase = ""

    // The adapter as last seen, and since when (ms): Quickshell shows a new one
    // before its state is read, so `enabled` can flip just after it appears.
    // shortcut: a switch from elsewhere within 2 s of a new adapter (or of the
    // scene's creation) snaps instead of playing; upgrade to BlueZ's PowerState
    // transitions if Quickshell exposes them reliably.
    property var _adapter: null
    property real _since: 0
    readonly property var adapter: BluetoothService.adapter
    onAdapterChanged: _fresh()
    Component.onCompleted: _fresh()

    // The adapter is new or gone: a change of state is it loading or leaving
    function _fresh() {
        const a = BluetoothService.adapter;
        if (a !== _adapter) {
            _adapter = a;
            _since = Date.now();
        }
        return !BluetoothService.available || Date.now() - _since < 2000;
    }

    // When Orbit last asked for Bluetooth off (ms): BlueZ drops the links
    // before the adapter reads off, and those drops are the switch, not news
    property real offAskedAt: 0

    // Asks BlueZ to switch the adapter; the scene follows once it has
    function turn(on) {
        if (!BluetoothService.available || on === scene.btOn)
            return;
        // Asked from here: the answer is a switch, however new the adapter
        _since = 0;
        if (!on)
            offAskedAt = Date.now();
        BluetoothService.setBluetoothEnabled(on);
        if (on)
            stillOff.restart();
    }

    // The adapter changed state: play its one-shot
    function follow(on) {
        if (on)
            stillOff.stop();
        at = scene.fxTime;
        _phase = _fresh() ? "" : OnOff.phaseFor(on, scene.motion, seen);
        // The bang's wave on the ring plane (none with Reduce motion: emitWave checks)
        if (_phase === "bang")
            scene.emitWave(true);
        scene.wake();
    }

    // One shot after turn(true), never running otherwise
    Timer {
        id: stillOff
        interval: 3000
        onTriggered: {
            if (!onOff.scene.btOn)
                onOff.scene.explain(Guide.blockedNote());
        }
    }
}
