import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "../device"
import "../device/DeviceCatalog.js" as Catalog

// Offer card for a newly found, unpaired device
Rectangle {
    id: offer
    required property var scene
    readonly property var device: scene.offerAddress ? scene.deviceMap[scene.offerAddress] ?? null : null
    readonly property string offerText: device ? Catalog.deviceName(device) + " can be paired" : ""
    // The last text shown, so the pill keeps its width while it fades out
    property string lastText: ""
    onOfferTextChanged: if (offerText)
        lastText = offerText
    Component.onCompleted: {
        if (offerText)
            lastText = offerText;
        _keepIcon();
    }
    // The icon Orbit guesses for it (or its picture), kept the same way
    readonly property string kind: device ? Catalog.resolve(device, scene.prefs.glyphOverrides) : ""
    readonly property string image: device ? scene.prefs.imageFor(device) : ""
    property string lastKind: "bluetooth"
    property string lastImage: ""
    function _keepIcon() {
        if (kind) {
            lastKind = kind;
            lastImage = image;
        }
    }
    onKindChanged: _keepIcon()
    onImageChanged: _keepIcon()
    readonly property bool shown: !!device && !device.connected && !(device.paired || device.bonded) && !scene.cardOpen && !scene.dragBody
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: (scene.glass ? Math.round(scene.height * 0.1) : Theme.spacingS) + Theme.spacingXL
    width: Math.min(parent.width - Theme.spacingL * 2, offerRow.implicitWidth + Theme.spacingL * 2)
    // A long name wraps (its width is capped): the pill grows to hold it
    height: Math.max(Theme.fontSizeSmall + Theme.spacingXL, offerRow.implicitHeight + Theme.spacingM)
    radius: height / 2
    color: scene.night.smoke(0.8)
    border.width: 1
    border.color: Theme.withAlpha(scene.night.primary, 0.45)
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    z: 20
    Behavior on opacity {
        NumberAnimation {
            duration: 220
        }
    }

    Row {
        id: offerRow
        anchors.centerIn: parent
        spacing: Theme.spacingS
        DeviceGlyph {
            objectName: "offerGlyph"
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.fontSizeSmall + 4
            height: width
            kind: offer.lastKind
            imageSource: offer.lastImage
            color: offer.scene.night.ink(0.85)
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: offer.offerText || offer.lastText
            color: offer.scene.night.ink(0.85)
            width: Math.min(implicitWidth, offer.scene.width * 0.5)
            font.pixelSize: Theme.fontSizeSmall - 1
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: connectText.implicitWidth + Theme.spacingL
            height: Theme.fontSizeSmall + Theme.spacingM
            radius: height / 2
            color: connectArea.containsMouse ? Theme.withAlpha(offer.scene.night.primary, 0.4) : Theme.withAlpha(offer.scene.night.primary, 0.25)
            StyledText {
                id: connectText
                anchors.centerIn: parent
                text: "Connect"
                color: offer.scene.night.primary
                font.pixelSize: Theme.fontSizeSmall - 1
                font.weight: Font.Medium
            }
            MouseArea {
                id: connectArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: offer.scene.acceptOffer()
            }
        }
        DankIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "close"
            size: 15
            color: offer.scene.night.ink(0.55)
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: offer.scene.dismissOffer()
            }
        }
    }
}
