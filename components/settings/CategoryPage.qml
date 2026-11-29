import QtQuick
import qs.Common
import qs.Widgets

// One category of the settings: its title, then its settings as children,
// the rare ones under a fold ("Advanced", always open while a search filters)
// and a button that puts the page's settings back to their defaults.
// A page shows only while its category is open, or, during a search, only if
// it has a match; inside it a setting shows if it matches (see shown()).
Item {
    id: page

    required property var view
    required property string category
    // The settings and rows of the category go in the column, under the title
    default property alias content: body.data
    // The rare settings, folded under "Advanced" while browsing
    property alias advanced: advancedBody.data
    property bool advancedOpen: false
    // Two clicks: the first arms "Reset this page", the second resets
    property bool resetArmed: false
    property bool resettable: false

    readonly property var info: view.info(category)
    readonly property bool reduceMotion: SettingsData.reduceMotion

    // Whether the setting `key` shows: always while browsing (the page itself
    // is shown or hidden), only the matches while a search filters
    function shown(key) {
        return !view.filtering || view.hits[key] === true;
    }

    function label(key) {
        return view.label(key);
    }

    function help(key) {
        return view.help(key);
    }

    // The setting called `key` among the children, looking everywhere below
    function _find(item, key) {
        for (const child of item.children) {
            if (child.settingKey === key)
                return child;
            const inside = _find(child, key);
            if (inside)
                return inside;
        }
        return null;
    }

    // The rows that hold a setting with a default (DMS's setting widgets, the Wired delay row)
    function _rows(item, out) {
        for (const child of item.children) {
            if (child.settingKey !== undefined && child.defaultValue !== undefined && child.value !== undefined)
                out.push(child);
            else
                _rows(child, out);
        }
        return out;
    }

    // Puts every setting of the page back to its default. Only what differs is
    // written: each write rewrites DMS's settings file and reloads every surface.
    // shortcut: one write per changed setting, not one batch; batch through SettingsData if a page grows past a dozen
    function reset() {
        const settings = view.settings;
        if (!settings)
            return;
        const stored = key => String(settings.loadValue(key, undefined));
        for (const row of _rows(column, [])) {
            const key = row.settingKey, def = row.defaultValue;
            if (stored(key) === "undefined" || stored(key) === String(def))
                continue;
            // DMS's toggle, slider and text rows save a new value themselves...
            row.value = def;
            // ...a selection row and the Wired delay row do not
            if (stored(key) !== String(def))
                settings.saveValue(key, def);
        }
    }

    // Frames the setting `key` for a moment: full, held, then one fade. With
    // Reduce motion it stays lit until the next click on the page.
    function light(key) {
        const target = _find(column, key);
        if (!target)
            return;
        if (_find(advancedBody, key))
            advancedOpen = true;
        // The frame lives inside the setting, so it follows the layout settling
        frame.parent = target;
        fade.stop();
        frame.opacity = 1;
        if (!reduceMotion)
            fade.start();
    }

    visible: view.filtering ? (view.counts[category] || 0) > 0 : view.current === category
    width: parent ? parent.width : 0
    implicitHeight: column.implicitHeight
    // After the Repeaters of the page have built their rows
    Component.onCompleted: Qt.callLater(() => page.resettable = page._rows(column, []).length > 0)

    // Brief fade in when the page appears (100 ms for a filter, 150 ms for a category)
    onVisibleChanged: {
        if (!visible || reduceMotion)
            return;
        enter.duration = view.filtering ? 100 : 150;
        enter.restart();
    }
    NumberAnimation {
        id: enter
        target: column
        property: "opacity"
        from: 0
        to: 1
        easing.type: Easing.OutCubic
    }

    Connections {
        target: page.view
        function onLitCountChanged() {
            // After the page is shown and laid out
            if (page.view.current === page.category)
                Qt.callLater(page.light, page.view.litKey);
        }
    }

    TapHandler {
        // Only matters to a lit frame that Reduce motion keeps; passive: the settings still get their clicks
        enabled: frame.opacity > 0 && page.reduceMotion
        gesturePolicy: TapHandler.ReleaseWithinBounds
        grabPermissions: PointerHandler.ApprovesTakeOverByAnything
        onTapped: frame.opacity = 0
    }

    Rectangle {
        id: frame
        // Over the setting's background, under its controls
        z: -1
        anchors.fill: parent
        anchors.margins: -Theme.spacingXS
        opacity: 0
        visible: opacity > 0
        radius: Theme.cornerRadius / 2
        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
        border.width: 1
        border.color: Theme.primary
    }
    SequentialAnimation {
        id: fade
        PauseAnimation {
            duration: 300
        }
        NumberAnimation {
            target: frame
            property: "opacity"
            to: 0
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    Column {
        id: column
        width: parent.width
        spacing: Theme.spacingM

        Row {
            spacing: Theme.spacingS
            height: 28
            DankIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: page.info.icon
                size: 20
                color: Theme.primary
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: page.info.name
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Bold
                color: Theme.surfaceText
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: !page.view.compact
                text: "· " + page.info.help
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }
        }

        Column {
            id: body
            width: parent.width
            spacing: Theme.spacingM
        }

        // The fold over the rare settings
        Item {
            id: fold
            visible: !page.view.filtering && advancedBody.children.length > 0
            width: foldRow.width
            height: 28
            Accessible.role: Accessible.Button
            Accessible.name: "Advanced"
            Accessible.checkable: true
            Accessible.checked: page.advancedOpen
            Accessible.onPressAction: page.advancedOpen = !page.advancedOpen
            Row {
                id: foldRow
                height: parent.height
                spacing: Theme.spacingXS
                DankIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: page.advancedOpen ? "expand_less" : "expand_more"
                    size: 18
                    color: Theme.surfaceVariantText
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Advanced"
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: Theme.surfaceVariantText
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: page.advancedOpen = !page.advancedOpen
            }
        }
        Column {
            id: advancedBody
            visible: page.view.filtering || page.advancedOpen
            width: parent.width
            spacing: Theme.spacingM
        }

        ActionButton {
            visible: !page.view.filtering && page.resettable
            text: page.resetArmed ? "Click again to reset" : "Reset this page"
            onClicked: {
                if (!page.resetArmed) {
                    page.resetArmed = true;
                    disarm.restart();
                    return;
                }
                page.resetArmed = false;
                disarm.stop();
                page.reset();
            }
        }
        Timer {
            id: disarm
            interval: 4000
            onTriggered: page.resetArmed = false
        }
    }
}
