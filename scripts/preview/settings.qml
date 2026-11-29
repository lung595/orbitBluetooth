import QtQuick
import QtQuick.Window
import qs.Common
import qs.Services
import "../.."

// Offscreen renders of the real settings page (rail, search, pages) with
// stand-ins for DMS's setting widgets and made-up values.
// Usage: QT_QPA_PLATFORM=offscreen qml -I imports settings.qml -- <state> <out.png>
// States: default, category (Pop-up open), search ("sound"), jump (Enter on "sound":
//         the sounds switch lit), none (nothing matches), many (Audio details,
//         20 switches), battery (Scanning, with its battery pills), history (Battery,
//         with made-up discharges); suffixes: -light, -narrow, -reduce
Window {
    id: win
    readonly property var opts: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
    readonly property var parts: opts[0].split("-")
    readonly property string state: parts[0]
    readonly property string out: opts[1]
    readonly property bool narrow: parts.indexOf("narrow") > 0
    readonly property bool light: parts.indexOf("light") > 0
    // The jump stays lit only with Reduce motion: the fade is not a still image
    readonly property bool reduce: parts.indexOf("reduce") > 0 || state === "jump"

    // 550 px is the width of the plugin page in DMS, 328 a small window's
    width: narrow ? 328 : 550 + Theme.spacingL * 2
    height: state === "many" ? 960 : 640
    visible: true

    // The search field is the item that holds the view; no private name is needed
    function findField(item) {
        if (item.focusField && item.view)
            return item;
        for (const child of item.children) {
            const found = findField(child);
            if (found)
                return found;
        }
        return null;
    }

    // What the daemon would publish: a headset that lasts about 30 h (five
    // discharges this week), and a mouse still learning
    function stageHistory() {
        const H = 3600000, now = Date.now();
        const s = (ago, hours, from, to) => ({
                    "start": now - ago * H,
                    "end": now - (ago - hours) * H,
                    "from": from,
                    "to": to
                });
        PluginService.globalVars = {
            "orbitBluetooth": {
                "batteryHistory": {
                    "AA:00:00:00:00:01": {
                        "name": "WH-1000XM6",
                        "hours": 30.4,
                        "usable": 6,
                        "week": [s(150, 9, 100, 70), s(110, 4, 70, 57), s(80, 12, 95, 55), s(30, 6, 100, 80), s(8, 5, 80, 63)]
                    },
                    "AA:00:00:00:00:02": {
                        "name": "MX Master 3S",
                        "hours": 0,
                        "usable": 1,
                        "week": [s(140, 120, 90, 82)]
                    }
                }
            }
        };
    }

    Component.onCompleted: {
        if (light) {
            Theme.isLightMode = true;
            Theme.primary = "#4B6818";
            Theme.primaryText = "#FFFFFF";
            Theme.surface = "#FAFAF2";
            Theme.surfaceContainer = "#EEEFE6";
            Theme.surfaceContainerHigh = "#E8E9E0";
            Theme.surfaceContainerHighest = "#E2E3DA";
            Theme.outline = "#75786B";
            Theme.surfaceText = "#1A1C16";
            Theme.surfaceVariantText = "#44483B";
        }
        SettingsData.reduceMotion = reduce;
        drive.start();
    }

    // The picture is taken from the content, which has no background of its own
    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }
    Item {
        x: Theme.spacingL
        y: Theme.spacingL
        width: parent.width - Theme.spacingL * 2
        height: parent.height - Theme.spacingL * 2
        OrbitBluetoothSettings {
            id: page
            width: parent.width
        }
    }

    Timer {
        id: drive
        interval: 400
        onTriggered: {
            const view = win.findField(page).view;
            if (win.state === "category")
                view.open("popup", "");
            else if (win.state === "battery")
                view.open("scanning", "");
            else if (win.state === "look")
                view.open("look", "");
            else if (win.state === "history") {
                win.stageHistory();
                view.open("battery", "");
            } else if (win.state === "many")
                view.open("audio", "");
            else if (win.state === "search")
                view.query = "sound";
            else if (win.state === "none")
                view.query = "xylophone synth";
            else if (win.state === "jump") {
                view.query = "sound";
                view.openFirst();
            }
            snap.start();
        }
    }
    Timer {
        id: snap
        interval: 900
        onTriggered: win.contentItem.grabToImage(r => {
            r.saveToFile(win.out);
            Qt.quit();
        })
    }
}
