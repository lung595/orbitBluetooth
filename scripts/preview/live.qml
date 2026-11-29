import QtQuick
import QtQuick.Window
import QtQuick.Controls.Material
import Quickshell.Services.Pipewire
import qs.Common
import qs.Services
import "../../components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// The bar popout's scene at its real size, in a window that stays open, with
// mock devices (the shot.qml "orbit" set) and a panel to switch Reduce motion
// and to play the events that start the scene's effects (connect, low
// battery, a new device, reopening the view...), to see them move 1:1
// before a release.
// Window: scripts/preview/live.sh
// Check mode, for agents (renders once, then quits; new=<ms> brings a new
// device in at that time, after the view's first 3 s for its comet):
//   qml-qt6 -I imports live.qml -- shot <out.png> [reduce] [pill] [after=<ms>] [new=<ms>]
// pill.qml shows the bar pill at the bottom of the panel (it reads `scene` and `win`).
Window {
    id: win
    readonly property var args: {
        const a = Qt.application.arguments;
        const i = a.indexOf("--");
        return i >= 0 ? a.slice(i + 1) : [];
    }
    readonly property bool shot: args[0] === "shot"
    readonly property string out: shot ? args[1] ?? "" : ""
    readonly property var afterArg: args.find(a => a.startsWith("after="))
    // Without after=, the capture waits as long as shot.qml's "orbit" does
    readonly property int after: afterArg ? Number(afterArg.slice(6)) : 2650
    readonly property var newArg: args.find(a => a.startsWith("new="))

    // The made-up devices the events act on (Devices.js). The keyboard stays
    // paired and out of range (asleep), the headset charges (State.js)
    readonly property var connectable: ["D4:1A:88:10:5B:77", "98:7A:14:22:C1:0E"]
    readonly property string pad: "98:7A:14:22:C1:0E"
    readonly property string hideable: "F0:65:AE:31:9C:40"

    width: 20 + 520 + 20 + 300 + 20
    height: Math.max(frame.height + 40, Math.min(panel.contentHeight + 40, 900))
    visible: true
    color: "#101114"
    title: "Orbit : aperçu 1:1"

    readonly property double t: Date.now()

    // address -> the fields the events changed on that device
    property var changes: ({})
    // The made-up devices found while the view scans ("Nouvel appareil")
    property var found: []
    function addNew() {
        const names = ["Pulse Buds", "Studio Headset", "Pocket Speaker"];
        const n = found.length;
        found = found.concat([Devices.make("02:00:00:00:40:" + String(n + 1).padStart(2, "0"), names[n % names.length] + (n >= names.length ? " " + (n + 1) : ""), n % names.length === 2 ? "audio-speakers" : "audio-headset", false, false, 0)]);
        scene.refresh();
    }
    // Fresh objects on every change, so the scene's diff sees them; a device
    // answers connect and disconnect after a radio's delay
    readonly property var devices: Devices.list(false, 0).concat(found).map(d => Object.assign(d, changes[d.address], {
                "connect": () => radio.land(d.address, true),
                "disconnect": () => radio.land(d.address, false),
                "forget": () => win.change(d.address, {
                        "paired": false,
                        "bonded": false,
                        "connected": false
                    })
            }))
    function change(address, fields) {
        changes = Object.assign({}, changes, {
            [address]: Object.assign({}, changes[address], fields)
        });
        scene.refresh();
    }
    function bodyOf(address) {
        return scene.world.bodyList().find(b => b.address === address) ?? null;
    }

    // An event's button in the panel's two columns (a Grid with `cell`)
    component EventButton: Button {
        width: parent ? parent.cell : 0
        implicitHeight: 36
        topInset: 0
        bottomInset: 0
        leftPadding: 6
        rightPadding: 6
        font.pixelSize: 11
    }

    Timer {
        id: radio
        property var pending: []
        interval: 900
        function land(address, on) {
            pending = pending.concat([[address, on]]);
            start();
        }
        onTriggered: {
            const now = pending;
            pending = [];
            for (const [address, on] of now)
                win.change(address, {
                    "connected": on
                });
        }
    }

    Component.onCompleted: {
        PluginService.remember = true;
        SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
            "holeStyle": "blackhole",
            "chargeBeamStyle": "",
            "desktopBackdrop": 72
        });
        SettingsData.reduceMotion = args.indexOf("reduce") >= 0;
        Pipewire.playing = true;
        BluetoothService.discovering = true;
        BluetoothService.available = true;
        BluetoothService.enabled = true;
        PluginService.globalVars = State.globals("orbit", t);
        if (shot)
            capture.start();
        if (newArg)
            arrival.start();
    }

    // The window's colour, also under a capture (grabToImage leaves it out)
    Rectangle {
        anchors.fill: parent
        color: win.color
    }

    // Like the bar popout: 520 wide, 440 high or the open card's height
    Rectangle {
        id: frame
        x: 20
        y: 20
        width: 520
        height: Math.max(440, Math.ceil(scene.focusFitHeight))
        radius: Theme.cornerRadius
        color: scene.night.sky
        clip: true

        OrbitScene {
            id: scene
            anchors.fill: parent
            active: true
            autoScan: false
            previewDevices: win.devices
            audioRoute: fakeRoute
            foldVolume: true
            cornerRadius: Theme.cornerRadius
        }
    }

    FakeRoute {
        id: fakeRoute
        focusDevice: scene.focusBody ? scene.focusBody.device : null
    }

    Timer {
        id: reopen
        interval: 400
        onTriggered: scene.active = true
    }

    Timer {
        id: arrival
        interval: win.newArg ? Number(win.newArg.slice(4)) : 0
        onTriggered: win.addNew()
    }

    Timer {
        id: capture
        interval: win.after
        onTriggered: win.contentItem.grabToImage(r => {
                r.saveToFile(win.out);
                Qt.quit();
            })
    }

    Flickable {
        id: panel
        Material.theme: Material.Dark
        Material.accent: Theme.primary
        x: 20 + 520 + 20
        y: 20
        width: 300
        height: win.height - 40
        contentHeight: column.implicitHeight
        clip: true

        Column {
            id: column
            width: parent.width
            spacing: 2

            // Not checkable: the switch only shows the setting, which the click moves
            Switch {
                width: column.width
                implicitHeight: 32
                padding: 0
                font.pixelSize: 12
                checkable: false
                checked: SettingsData.reduceMotion
                text: "Réduire les animations"
                onClicked: SettingsData.reduceMotion = !checked
            }

            Label {
                text: "Événements"
                font.bold: true
                topPadding: 10
                bottomPadding: 2
            }
            Grid {
                columns: 2
                spacing: 6
                readonly property real cell: (column.width - spacing) / 2

                EventButton {
                    text: "Connecter un appareil"
                    onClicked: {
                        const b = win.connectable.map(win.bodyOf).find(b => b && !b.connected && b.phase === "idle");
                        if (b)
                            scene.startConnect(b);
                    }
                }
                EventButton {
                    text: "Déconnecter"
                    onClicked: {
                        const b = win.connectable.map(win.bodyOf).find(b => b && b.connected && b.phase === "idle");
                        if (b)
                            scene.startDisconnect(b);
                    }
                }
                EventButton {
                    readonly property bool low: (win.changes[win.pad]?.battery ?? 1) < 0.15
                    text: low ? "Batterie normale" : "Batterie faible"
                    onClicked: win.change(win.pad, {
                            "battery": low ? 0.72 : 0.09
                        })
                }
                EventButton {
                    text: "Nouvel appareil"
                    onClicked: win.addNew()
                }
                EventButton {
                    text: "Rouvrir la vue"
                    onClicked: {
                        scene.active = false;
                        reopen.restart();
                    }
                }
                EventButton {
                    readonly property bool hidden: scene.prefs.isHidden(win.hideable)
                    text: hidden ? "Ramener l'appareil" : "Cacher un appareil"
                    onClicked: hidden ? scene.unhide(win.hideable) : scene.hideBody(win.bodyOf(win.hideable))
                }
                EventButton {
                    text: BluetoothService.enabled ? "Couper le Bluetooth" : "Allumer le Bluetooth"
                    onClicked: BluetoothService.setBluetoothEnabled(!BluetoothService.enabled)
                }
            }

            Loader {
                width: column.width
                source: "pill.qml"
            }
        }
    }
}
