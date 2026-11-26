import QtQuick

Text {
    property string name: ""
    property real size: 20
    // DMS ships the icon font under DCommon/ since 2.1 (DankCommon/ before):
    // try the new folder first and fall back to the old one. Newer DMS builds
    // embed the shell and have no /usr/share copy: install the font under
    // ~/.local/share/fonts and it is used as is, with no file to load.
    readonly property string installed: "DCommon Material Symbols Rounded"
    readonly property bool hasInstalled: Qt.fontFamilies().indexOf(installed) >= 0
    FontLoader {
        id: fl
        property bool old: false
        readonly property string font: "/assets/fonts/material-design-icons/variablefont/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
        source: hasInstalled ? "" : "file:///usr/share/quickshell/dms/" + (old ? "DankCommon" : "DCommon") + font
        onStatusChanged: if (status === FontLoader.Error && !old)
            old = true
    }
    text: name
    font.family: hasInstalled ? installed : fl.name
    font.pixelSize: size
    width: size
    height: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
