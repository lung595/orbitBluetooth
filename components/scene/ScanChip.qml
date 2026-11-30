import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.Services
import qs.Widgets
import "ScanWave.js" as ScanWave

// Scan chip. On glass it is centered, carries its own smoky pill so it
// reads on any wallpaper, and only shows while the widget is in use. While
// a scan runs it counts the strangers found and a click stops it.
Rectangle {
    required property var scene

    anchors.top: parent.top
    anchors.right: scene.glass ? undefined : parent.right
    anchors.horizontalCenter: scene.glass ? parent.horizontalCenter : undefined
    anchors.margins: Theme.spacingS
    anchors.topMargin: scene.glass ? Math.round(scene.height * 0.07) : Theme.spacingS
    height: Theme.fontSizeSmall + Theme.spacingM
    width: chipRow.implicitWidth + Theme.spacingL
    radius: height / 2
    color: scene.glass ? (chipArea.containsMouse ? Qt.tint(scene.night.smoke(0.78), scene.night.ink(0.06)) : scene.night.smoke(0.6)) : chipArea.containsMouse ? scene.night.ink(0.12) : scene.night.ink(0.06)
    border.width: scene.glass ? 1 : 0
    border.color: scene.night.ink(0.08)
    readonly property bool shown: scene.btOn && !scene.cardOpen && (!scene.glass || scene.interacting || scene.discovering)
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity {
        NumberAnimation {
            duration: 220
        }
    }

    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: Theme.spacingXS
        // One fixed square for the three marks (dot, arc, stop), so hovering
        // a scan never changes the chip's width
        Item {
            id: mark
            width: Theme.fontSizeSmall - 2
            height: width
            anchors.verticalCenter: parent.verticalCenter
            readonly property bool stopping: scene.discovering && chipArea.containsMouse

            // Idle: a dim dot, the chip waits for a click
            Rectangle {
                objectName: "scanDot"
                anchors.centerIn: parent
                width: Theme.spacingXS + 2
                height: width
                radius: width / 2
                color: scene.night.ink(0.35)
                visible: !scene.discovering
            }
            // Scanning: a short arc on a faint ring. Static geometry; only the
            // rotation follows the effects clock, one turn per wave
            // (ScanWave.EVERY), head at 12 o'clock as a wave leaves the core
            Shape {
                Accessible.ignored: true
                objectName: "scanArc"
                anchors.fill: parent
                visible: scene.discovering && !mark.stopping
                preferredRendererType: Shape.CurveRenderer
                rotation: scene.discovering && scene.active && scene.motion ? 360 * (((scene.fxTime - scene.scanFrom) % ScanWave.EVERY) / ScanWave.EVERY) : 0
                ShapePath {
                    strokeColor: scene.night.ink(0.2)
                    strokeWidth: 1.5
                    fillColor: "transparent"
                    PathAngleArc {
                        centerX: mark.width / 2
                        centerY: mark.height / 2
                        radiusX: mark.width / 2 - 1
                        radiusY: radiusX
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
                ShapePath {
                    strokeColor: scene.night.primary
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    // The head leads at -90° (12 o'clock), the tail trails behind it
                    PathAngleArc {
                        centerX: mark.width / 2
                        centerY: mark.height / 2
                        radiusX: mark.width / 2 - 1
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: -100
                    }
                }
            }
            // Hovered while scanning: a click stops it
            Rectangle {
                objectName: "scanStop"
                anchors.centerIn: parent
                width: Math.round(mark.width * 0.6)
                height: width
                radius: 1.5
                color: scene.night.ink(0.8)
                visible: mark.stopping
            }
        }
        StyledText {
            // While scanning, the devices around that are neither paired nor connected
            text: !scene.discovering ? "Scan" : scene.foundCount > 0 ? "Scanning \u00b7 " + scene.foundCount : "Scanning"
            color: scene.night.ink(0.75)
            font.pixelSize: Theme.fontSizeSmall - 1
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: chipArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: scene.discovering ? scene.stopScan() : scene.startScan()
    }
    Accessible.role: Accessible.Button
    Accessible.name: scene.discovering ? "Stop scanning" : "Scan for devices"
    Accessible.onPressAction: scene.discovering ? scene.stopScan() : scene.startScan()
}
