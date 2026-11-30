import QtQuick
import qs.Common
import qs.Widgets

// The device's name. Paired devices: click to rename (a pencil shows on
// hover, so the click is found), Enter to save, Escape to cancel, an empty
// name gives the device its own name back.
Item {
    id: nameBox
    required property var card
    readonly property bool canRename: card.body?.paired ?? false
    readonly property bool editing: card.scene.renaming && canRename
    width: parent.width
    height: nameLabel.implicitHeight + 6

    // Hover hint: a soft pill that hugs the name
    Rectangle {
        anchors.centerIn: nameLabel
        // Widened on both sides for the pencil, so it stays centred on the name
        width: Math.min(nameBox.width, (nameBox.editing ? nameInput.contentWidth : nameLabel.contentWidth) + Theme.spacingM * 2 + (pencil.visible ? (pencil.width + 4) * 2 : 0))
        height: parent.height
        radius: height / 2
        color: nameBox.card.paper.fg(nameBox.editing ? 0.08 : 0.05)
        visible: nameBox.editing || nameHover.containsMouse
    }

    StyledText {
        id: nameLabel
        anchors.centerIn: parent
        width: parent.width - Theme.spacingM * 2
        horizontalAlignment: Text.AlignHCenter
        text: nameBox.card.body?.name ?? ""
        color: nameBox.card.ink
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
        visible: !nameBox.editing
    }

    DankIcon {
        id: pencil
        objectName: "renamePencil"
        // Right after the centred text, kept inside the box for a long name
        x: Math.min(nameBox.width - width, nameLabel.x + (nameLabel.width + nameLabel.contentWidth) / 2 + 4)
        anchors.verticalCenter: nameLabel.verticalCenter
        name: "edit"
        size: 14
        color: nameBox.card.paper.fg(0.5)
        visible: nameHover.containsMouse && !nameBox.editing
    }

    MouseArea {
        id: nameHover
        anchors.fill: parent
        enabled: nameBox.canRename && !nameBox.editing
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onClicked: {
            nameInput.text = nameBox.card.body.name;
            nameBox.card.scene.renaming = true;
            nameInput.forceActiveFocus();
            nameInput.selectAll();
        }
    }

    TextInput {
        id: nameInput
        anchors.centerIn: parent
        width: parent.width - Theme.spacingM * 2
        horizontalAlignment: TextInput.AlignHCenter
        visible: nameBox.editing
        color: nameBox.card.ink
        selectionColor: Theme.withAlpha(Theme.primary, 0.35)
        selectedTextColor: nameBox.card.ink
        font.family: nameLabel.font.family
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
        // BlueZ names are at most 248 bytes
        maximumLength: 60
        clip: true
        // Enter, or clicking elsewhere, saves. Escape (handled here
        // and by the scene's Shortcut) clears `renaming` first, so
        // the focus loss that follows saves nothing.
        onEditingFinished: {
            if (nameBox.card.scene.renaming)
                nameBox.card.scene.rename(nameBox.card.body, text);
        }
        Keys.onEscapePressed: event => {
            nameBox.card.scene.renaming = false;
            event.accepted = true;
        }
    }

    // Pulled down, the name closes the card (CardSlide); a click still
    // renames. On the box, not on an item above the MouseArea: there it
    // would take the press and the click would be lost. Never while
    // editing, where a drag selects text
    PullHandler {
        slide: nameBox.card.slide ?? null
        enabled: !nameBox.editing && (slide?.pullable ?? false)
    }
}
