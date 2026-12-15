import QtQuick
import Quickshell
import qs.Common
import qs.Services
import "components/battery"
import "components/common"
import "components/delay"
import "components/noise"
import "components/together"
import "components/volume"
import "components/wear"
import "diagnostics/Log.js" as Log

// Event-driven bookkeeping shared by every surface. BlueZ exposes neither a
// connection timestamp, a charging state nor a discharge rate, so we record
// them ourselves and merge what UPower knows.
// Everything reacts to D-Bus property changes.
// The only processes are the noise-control helper (see AncService), only
// while a supported headset is connected and being controlled (or, with
// "Pause when you take the headset off" on, while a Sony headset with a
// wearing sensor is connected).
// Privacy: all data stays in memory for the current session, except the
// battery history file (BatteryHistoryStore: sessions under a salted hash,
// no address, no name); nothing is sent anywhere, and nothing here uses the
// network.
Item {
    id: root

    // One memory write each way: which surfaces are alive shows in a report
    Component.onCompleted: Log.event("ORB-I020", {
        "surface": "daemon"
    })
    Component.onDestruction: Log.event("ORB-I021", {
        "surface": "daemon"
    })

    property var pluginService: null
    property string pluginId: "orbitBluetooth"

    // Uninstalling erases what DMS keeps for the plugin (value 12, D259)
    UninstallSweep {
        pluginId: root.pluginId
    }

    // Noise control (ANC) for headphones: address -> helper snapshot
    Prefs {
        id: prefs
    }

    readonly property alias anc: ancService

    AncService {
        id: ancService
        active: prefs.ancEnabled
        engine: prefs.ancEngine
        chatOffOnDisconnect: prefs.ancChatOff
        wearPause: prefs.wearPause
        publish: map => root._publish("anc", map)
    }

    // Pauses the music when a Sony headset comes off, resumes it on return
    WearPause {
        id: wearPause
        ancService: ancService
        together: audioRoute.together
        active: prefs.wearPause
    }

    // "Real device pictures" was removed after 1.15 (Orbit no longer uses the
    // network at all). What an earlier version downloaded is erased once,
    // and its switch turned off, so this never runs again
    readonly property bool _oldPictures: prefs.oldRealPictures
    on_OldPicturesChanged: Qt.callLater(_eraseOldPictures)
    function _eraseOldPictures() {
        if (!_oldPictures)
            return;
        Quickshell.execDetached(["rm", "-rf", "--", Paths.strip(Paths.xdgCache) + "/" + prefs.pluginId + "/pictures"]);
        prefs.set("realPictures", false);
    }

    // The two volumes of Bluetooth audio devices: the device's own level and
    // this PC's level (D249, D255)
    AudioRoute {
        id: audioRoute
        prefs: prefs
        publish: map => root._publish("route", map)
    }

    readonly property alias route: audioRoute

    // The card's codec switch: here, so a card closed mid-switch still
    // resumes what was playing
    CodecSwitcher {
        id: codecSwitcher
        route: audioRoute
    }

    readonly property alias codecs: codecSwitcher

    // The card's star: Orbit connects the favourites when Bluetooth turns on
    FavouriteConnect {
        favourites: prefs.favouriteDevices
    }

    // Bluetooth turns itself off when nothing has been connected for a while
    AutoOff {
        active: prefs.autoOff
        minutes: prefs.autoOffMinutes
    }

    // What the user listens to together, kept for the ghost group (D299)
    HabitLog {
        session: audioRoute.together
        prefs: prefs
    }

    // The volume keys and Orbit's smart steps, on the user's word only
    // (D265, NAK-214)
    VolumeKeys {
        id: keyBinder
        prefs: prefs
        Component.onCompleted: claim()
    }

    // Settings of features removed after 1.15 (the pairing sheet under the
    // bar, with the addresses refused with "Don't offer again"; Orbit OSD;
    // the old volume keys flags) are cleared once
    readonly property bool _retired: prefs.retiredSettings
    // After the change, not inside it: writing the settings from here would
    // re-run this binding while it is being evaluated (a binding loop)
    on_RetiredChanged: Qt.callLater(_clearRetired)
    function _clearRetired() {
        if (!_retired)
            return;
        for (const key of prefs.retiredKeys)
            prefs.set(key, null);
    }

    // Pairing prompts. DMS only shows its pairing dialog from the native
    // Bluetooth panel, which Orbit replaces: without this, a headset asking
    // for a passkey confirmation (e.g. FreeBuds) waits in vain, gives up and
    // retries every few seconds, which looks like random disconnects. The
    // user still accepts or declines in DMS's own dialog.
    Connections {
        target: DMSService

        function onBluetoothPairingRequest(data) {
            const modal = PopoutService.ensureBluetoothPairingModal();
            if (!modal || modal.token === data.token)
                return;
            modal.show(data);
        }
    }

    // The anonymous report, built only when asked for (docs/DEBUGGING.md)
    ReportService {
        id: reportService
        prefs: prefs
        surfaces: ({
                "daemon": true
            })
    }

    // "Disconnect after a delay": one single-shot timer per pending delay (D423)
    DisconnectDelays {
        id: disconnectDelays
        publish: value => root._publish("disconnectDelays", value)
    }

    // The commands of `dms ipc call orbitBluetooth` (OrbitIpc)
    OrbitIpc {
        ancService: ancService
        wear: wearPause
        route: audioRoute
        keys: keyBinder
        prefs: prefs
        report: reportService
        delays: disconnectDelays
        publish: (name, value) => root._publish(name, value)
    }

    function _publish(name, value) {
        PluginService.setGlobalVar(pluginId, name, value);
    }

    // Connection times, battery history and UPower facts of every device
    DeviceLog {
        publish: (name, value) => root._publish(name, value)
        onLinked: (device, connected, initial) => {
            batteryWatch.linked(device, connected);
            notifier.linked(device, connected, initial);
        }
        onReading: (device, percent, charging) => batteryWatch.reading(device, percent, charging)
    }

    // Discharge sessions kept across restarts, for the "empty around" time
    // and the settings chart; the daemon is the file's only writer
    BatteryHistoryStore {
        id: batteryHistory
        pluginId: root.pluginId
    }
    BatteryWatch {
        id: batteryWatch
        store: batteryHistory
        threshold: prefs.lowBattery
        dnd: SessionData.doNotDisturb
        publish: (name, value) => root._publish(name, value)
        onLow: (device, percent) => notifier.lowBattery(device, percent)
    }

    // Connected / disconnected and low-battery popups, told once here
    // whatever surfaces are open
    Notifier {
        id: notifier
        prefs: prefs
        dnd: SessionData.doNotDisturb
        adapterOn: BluetoothService.enabled
    }
}
