import QtQuick

// Mirrors DMS's StyledText defaults (wrap, elide, vertical centering) so
// previews lay text out like the real shell does
Text {
    // DMS picks its mono font from the user's setting; previews use the generic one
    property bool isMonospace: false
    font.family: isMonospace ? "monospace" : Qt.application.font.family
    font.pixelSize: 14
    color: "white"
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
