import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test that a lone charging headset has a charging beam you can see while the
// ring stands still. The Control Center tile rebuilds the scene with
// orbitTime 0 on each open, and with Reduce motion (or an idle desktop widget)
// the ring never turns from there. Slot 0 used to start straight behind the
// host, so the device sat on the core and its beam was 0 px long: it showed
// only while the device was dragged away. The real scene, sized like the tile.
// Run with tests/qml/run.sh.
Item {
    id: h
    width: 500
    height: 314

    readonly property string headset: "02:00:00:00:10:06"

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        // The headset alone (the made-up battery log has it charging)
        previewDevices: Devices.list(false, 0).filter(d => d.address === h.headset)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    // The charging beam of a body: the item that has `span` and `start`
    function beamOf(item) {
        for (const child of item.children) {
            if ("span" in child && "start" in child && child.body?.address === h.headset)
                return child;
            const found = beamOf(child);
            if (found)
                return found;
        }
        return null;
    }

    Component.onCompleted: {
        SettingsData.reduceMotion = true;
        PluginService.globalVars = State.globals("orbit", Date.now());
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: {
            const beam = h.beamOf(scene.world);
            tally.check("the headset is charging and has a beam", [beam !== null, beam?.body.charging, beam?.visible], [true, true, true]);
            tally.check("Reduce motion: the ring has not turned (orbitTime 0)", scene.orbitTime, 0);
            tally.check("the beam is long enough to be seen (span > 40 px)", beam.span > 40, true);
            print("     (span " + beam.span.toFixed(1) + " px)");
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
