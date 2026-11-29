import QtQuick
import qs.Common
import qs.Services
import "../common"
import "../centre"
import "../device"
import "../device/Battery.js" as Battery
import "../device/DeviceCatalog.js" as Catalog
import "../device/MiniOrbit.js" as MiniOrbit
import "../device/TileText.js" as TileText
import "Depth.js" as Depth

// The desktop widget's watch face, when the widget is too small for the orbit
// (TileText.watchMode): this computer's glyph with the connected devices on
// the bar pill's still mini-orbit around it, each ringed by its battery, over
// the widget's veil. A click does nothing here. Nothing runs at rest:
// MiniOrbitMotion moves the glyphs for two seconds after a change.
// shortcut: no names on hover and three devices at most (the pill's rule),
// upgrade if people cannot tell their glyphs apart
Item {
    id: face

    property var previewDevices: []     // fake device objects, for previews and tests

    readonly property Prefs prefs: Prefs {}
    readonly property NightColors night: NightColors {}
    readonly property var globals: PluginService.globalVars[prefs.pluginId] ?? ({})
    readonly property var power: globals.power ?? ({})
    readonly property var connected: (BluetoothService.adapter?.devices?.values ?? []).concat(previewDevices).filter(d => d && d.connected && !prefs.isHidden(d.address))
    readonly property bool btOn: BluetoothService.enabled
    // The mini-orbit's icon size: the pill's geometry, as large as the face allows
    readonly property real unit: Math.min(width / 3, height / 1.6)
    readonly property color ink: btOn ? Qt.lighter(night.primary, 1.2) : night.ink(0.4)
    // A battery's arc, coloured as the orbit's (BodyArcs): green to amber to
    // red as the level falls, its own colour while charging
    readonly property var tints: ({
            "ok": night.success,
            "low": night.warning,
            "critical": night.error,
            "charging": night.charging
        })
    function tint(level, charging) {
        const s = Battery.stretch(level, charging);
        const a = tints[s.from], b = tints[s.to];
        if (s.t === 0)
            return a;
        return Qt.hsla(Battery.hueMix(a.hslHue, b.hslHue, s.t), Battery.along(a.hslSaturation, b.hslSaturation, s.t), Battery.along(a.hslLightness, b.hslLightness, s.t), Battery.along(a.a, b.a, s.t));
    }

    // The desktop's veil, the orbit's own (desktopBackdrop)
    Vignette {
        color: Qt.tint(face.night.skyDeep, Theme.withAlpha(face.night.primary, 0.07))
        strength: Depth.veilStrength(face.prefs.desktopBackdrop, 0)
    }

    MiniOrbitMotion {
        id: mini
        anchors.fill: parent
        devices: face.connected
        overrides: face.prefs.glyphOverrides
        bluetoothOn: face.btOn

        // This computer, at the centre as in the orbit (OrbitCore)
        DeviceGlyph {
            anchors.centerIn: parent
            width: face.unit * 0.6
            height: width
            kind: face.prefs.hostGlyph !== "auto" ? face.prefs.hostGlyph : (BatteryService.batteryAvailable ? "laptop" : "desktop")
            color: face.ink
            stroke: 1.4
        }

        Repeater {
            model: mini.glyphs
            Item {
                id: planet
                required property var modelData
                readonly property var device: mini.shown.find(d => d.address === modelData.key) ?? null
                readonly property var move: MiniOrbit.at(modelData, mini.e)
                readonly property var spot: MiniOrbit.place(mini.width / 2, mini.height / 2, face.unit, move.a, move.r)
                readonly property int level: TileText.level(device, face.power)
                x: spot.x - width / 2
                y: spot.y - height / 2
                width: spot.size
                height: width
                // In front of the computer on the near half, behind it on the far half and while sinking into it
                z: spot.depth - (move.r < 0.99 ? 2 : 0)
                opacity: move.o * spot.haze

                DeviceGlyph {
                    anchors.centerIn: parent
                    width: parent.width * 0.7
                    height: width
                    kind: planet.device ? Catalog.resolve(planet.device, face.prefs.glyphOverrides) : planet.modelData.kind
                    color: face.ink
                    stroke: 1.6
                }
                LevelArc {
                    anchors.centerIn: parent
                    visible: planet.level >= 0
                    radius: parent.width / 2
                    lineWidth: Math.max(1.5, parent.width / 18)
                    level: planet.level / 100
                    trackColor: face.night.ink(0.12)
                    levelColor: face.tint(planet.level, face.power[planet.modelData.key]?.state === 1)
                }
            }
        }
    }
}
