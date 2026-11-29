import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of what a screen reader finds in the orbit: each planet is a button
// named after its device and state, the core and the black hole are buttons,
// and the focus card's actions say what they do (a toggle says whether it is
// on). Orca itself is not run here: this reads the Accessible properties the
// Qt bridge would hand it. Run with tests/qml/run.sh.
Item {
    id: h
    width: 500
    height: 314

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }
    Tally {
        id: tally
    }

    // Every item below `from` that `test` accepts
    function all(from, test, out) {
        out = out || [];
        for (const child of from.children) {
            if (test(child))
                out.push(child);
            all(child, test, out);
        }
        return out;
    }
    function named(name) {
        return all(scene, i => i.visible && i.Accessible.name === name)[0] ?? null;
    }

    Component.onCompleted: {
        SettingsData.reduceMotion = true;
        PluginService.globalVars = State.globals("orbit", Date.now());
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            const planet = h.named("Xbox Wireless Controller, connected, 72 %");
            tally.check("a planet is a button named after its device, state and battery", planet?.Accessible.role, Accessible.Button);
            tally.check("charging is said too", h.named("WH-1000XM6, connected, 54 %, charging") !== null, true);
            tally.check("an unpaired one says so", h.named("AirPods Pro, not paired") !== null, true);
            tally.check("the core is a button", h.named("Scan for devices")?.Accessible.role, Accessible.Button);
            tally.check("so is the black hole, by what it holds", h.named("Hidden, none")?.Accessible.role, Accessible.Button);
            scene.focusOn(h.all(scene, i => i.address === "02:00:00:00:10:06" && "focusScale" in i)[0]);
        }
    }
    Timer {
        interval: 2500
        running: true
        onTriggered: {
            tally.check("the card's actions say what they do", ["Back", "Disconnect", "Hide", "Forget"].map(n => h.named(n)?.Accessible.role), [Accessible.Button, Accessible.Button, Accessible.Button, Accessible.Button]);
            const star = h.named("Favourite");
            tally.check("the star is a toggle, off", [star?.Accessible.checkable, star?.Accessible.checked], [true, false]);
            tally.finish();
        }
    }
    Timer {
        interval: 20000
        running: true
        onTriggered: {
            print("FAIL timed out");
            Qt.exit(1);
        }
    }
}
