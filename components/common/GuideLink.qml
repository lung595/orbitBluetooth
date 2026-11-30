import QtQuick
import qs.Common
import qs.Widgets
import "Guide.js" as Guide

// The GitHub mark, or a short word such as "Why?", as a link to one section
// of the guide. Opens the browser on click only; nothing is fetched by the
// plugin itself
Item {
    id: link

    property string anchor: ""
    property color color: "white"
    property color hoverColor: color
    property real size: 15
    // A word in place of the mark, where a sentence asks for a reason
    property string label: ""

    width: label ? word.implicitWidth + 8 : size + 10
    height: label ? word.implicitHeight + 6 : size + 10

    GitHubMark {
        visible: !link.label
        anchors.centerIn: parent
        size: link.size
        color: area.containsMouse ? link.hoverColor : link.color
    }
    StyledText {
        id: word
        visible: !!link.label
        anchors.centerIn: parent
        text: link.label
        font.pixelSize: Theme.fontSizeSmall - 1
        font.underline: area.containsMouse
        color: area.containsMouse ? link.hoverColor : link.color
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Qt.openUrlExternally(Guide.url(link.anchor))
    }
}
