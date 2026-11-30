import QtQuick
import qs.Services
import "../pairing"
import "../common/Guide.js" as Guide
import "../device/DeviceCatalog.js" as Catalog

// The connection flow behind the drag gestures: pair (after checking the
// device cannot also type, P115), connect, disconnect, cancel, forget, and
// what to say when one of them fails or never lands. Nothing runs between
// requests: each timer is a one-shot armed by one.
Item {
    id: connections
    required property var scene
    required property Repeater bodies   // the device bodies

    function startConnect(b) {
        if (!b || !b.device || b.connected || b.phase === "connecting")
            return;
        const d = b.device;
        b.phase = "connecting";
        b.connectStartedAt = Date.now();
        _arm(pendingTimer, "connecting", "connectStartedAt");
        connections.scene.wake();
        if (d.paired || d.bonded) {
            // Second drag of a headset that can also type: the user confirms
            if (d === _confirm) {
                confirmWait.stop();
                _confirm = null;
                profileCheck.allow(d);
            }
            BluetoothService.connectDeviceWithTrust(d);
            return;
        }
        BluetoothService.pairDevice(d, res => {
            // The user may have pulled it back out while pairing was in flight
            if (b.phase !== "connecting")
                return;
            if (res && res.error) {
                failConnect(b, "pair");
                return;
            }
            // Trust only after checking it cannot also type (P115)
            profileCheck.check(d, Catalog.families[Catalog.resolve(d, ({}))] || "", verdict => {
                if (verdict === "input") {
                    // Blocked until it is dragged in again, or forgotten
                    connections._confirm = d;
                    confirmWait.restart();
                    if (typeof ToastService !== "undefined")
                        ToastService.showWarning("Orbit: it can also send key presses, often for its buttons. Drag it in again within a minute to pair it anyway", profileCheck.guideUrl);
                    failConnect(b);
                    return;
                }
                if (verdict !== "ok") {
                    failConnect(b, "check");
                    return;
                }
                if (b.phase === "connecting" && !d.connected)
                    BluetoothService.connectDeviceWithTrust(d);
            });
        });
    }

    // A "headset" with a keyboard profile, waiting for a second drag (P115)
    property var _confirm: null
    Timer {
        id: confirmWait
        interval: 60000
        onTriggered: {
            profileCheck.deny(connections._confirm);
            connections._confirm = null;
        }
    }

    // why: "pair", "check" or "connect" (Guide.connectNote); omitted when
    // something else already said why (the keyboard-profile toast)
    function failConnect(b, why) {
        if (!b || b.phase !== "connecting")
            return;
        // Retry starts the same connection again, from where the device is
        if (why)
            connections.scene.explain(Object.assign(Guide.connectNote(why, Catalog.deviceName(b.device)), {
                "action": {
                    "label": "Retry",
                    "run": () => connections.startConnect(b)
                }
            }));
        b.phase = "idle";
        b.shake();
        connections.scene.sounds.play("error");
        connections.scene.wake();
    }

    // Abort an in-flight pairing/connection (device pulled back out of the belt)
    function cancelConnect(b) {
        if (!b || b.phase !== "connecting")
            return;
        const d = b.device;
        b.phase = "idle";
        b.cancelledAt = Date.now();
        if (d) {
            if (d.pairing)
                d.cancelPair();
            d.disconnect();
        }
        b.release();
        connections.scene.emitWave(false);
        connections.scene.sounds.play("disconnect");
        connections.scene.wake();
    }

    function startDisconnect(b) {
        if (!b || !b.device || !b.connected)
            return;
        b.phase = "disconnecting";
        b.disconnectStartedAt = Date.now();
        _arm(disconnectWatch, "disconnecting", "disconnectStartedAt");
        if (connections.scene.ancService && connections.scene.ancCapable(b))
            connections.scene.ancService.disconnectDevice(b.address);
        else
            b.device.disconnect();
        connections.scene.wake();
    }

    // Each pending request has its own deadline, counted from its own start
    // (stamp): one timer per kind, armed for the earliest deadline still
    // pending, so a second drag neither extends nor cuts the first one's wait.
    // Deadlines already passed were dealt with: they never re-arm it.
    function _arm(timer, phase, stamp) {
        const now = Date.now();
        let next = Infinity;
        for (let i = 0; i < bodies.count; i++) {
            const b = bodies.itemAt(i);
            const end = b ? b[stamp] + timer.timeout : 0;
            if (b && b.phase === phase && end > now)
                next = Math.min(next, end);
        }
        if (next === Infinity) {
            timer.stop();
            return;
        }
        timer.interval = next - now;
        timer.restart();
    }
    // The bodies of that kind whose deadline has passed
    function _due(timer, phase, stamp) {
        const now = Date.now(), due = [];
        for (let i = 0; i < bodies.count; i++) {
            const b = bodies.itemAt(i);
            if (b && b.phase === phase && now - b[stamp] >= timer.timeout)
                due.push(b);
        }
        return due;
    }

    // A disconnect that never lands (device busy, BlueZ refusing) would leave
    // the planet out of its slot while still connected: after 8 s it comes
    // back and says so. Nothing runs while no pull is pending.
    Timer {
        id: disconnectWatch
        property int timeout: 8000
        onTriggered: {
            for (const b of connections._due(disconnectWatch, "disconnecting", "disconnectStartedAt")) {
                if (!b.connected)
                    continue;
                b.phase = "idle";
                b.shake();
                connections.scene.sounds.play("error");
                connections.scene.explain(Guide.stuckNote(Catalog.deviceName(b.device)));
                connections.scene.wake();
            }
            connections._arm(disconnectWatch, "disconnecting", "disconnectStartedAt");
        }
    }

    // Unpairs the device, and drops what Orbit kept about it (its icon
    // choice, its star), so it comes back as new
    function forget(b) {
        if (!b || !b.device)
            return;
        connections.scene.clearFocus();
        connections.scene.prefs.setGlyphOverride(b.address, "auto");
        connections.scene.prefs.setFavourite(b.address, false);
        b.device.forget();
    }

    // The card's star. On: BlueZ trusts it (it may connect to this PC) and
    // Orbit connects it when Bluetooth turns on. Off: only Orbit's part;
    // Trusted stays, or the device would have to ask before each connection
    function setFavourite(b, on) {
        if (!b || !b.device)
            return;
        if (on)
            b.device.trusted = true;
        connections.scene.prefs.setFavourite(b.address, on);
    }

    // Any connection edge, including ones made elsewhere (auto-reconnect)
    function onBodyConnectionChanged(b, isConnected) {
        // BlueZ can still land a connection right after a cancel: undo it quietly
        if (isConnected && Date.now() - b.cancelledAt < 6000) {
            b.device.disconnect();
            return;
        }
        b.phase = "idle";
        if (isConnected) {
            b.celebrate();
            connections.scene.world.pulseCore();
            connections.scene.emitWave(true);
            connections.scene.sounds.play("connect");
        } else {
            b.release();
            // Bluetooth going off drops every link: the implosion says it, not
            // a wave and a sound per device (Notifier stays silent too).
            // shortcut: a switch made outside Orbit still plays the first drops
            // (BlueZ ends the links before Powered goes false), upgrade to the
            // adapter's Disabling state if Quickshell exposes it reliably
            const s = connections.scene;
            if (s.btOn && Date.now() - s.onOff.offAskedAt > 2000) {
                s.emitWave(false);
                s.sounds.play("disconnect");
            }
        }
        connections.scene.wake();
    }

    // A connect that never lands fails 25 s after its own start
    Timer {
        id: pendingTimer
        property int timeout: 25000
        onTriggered: {
            for (const b of connections._due(pendingTimer, "connecting", "connectStartedAt"))
                if (!b.connected)
                    connections.failConnect(b, b.device && (b.device.paired || b.device.bonded) ? "connect" : "pair");
            connections._arm(pendingTimer, "connecting", "connectStartedAt");
        }
    }

    ProfileCheck {
        id: profileCheck
    }
}
