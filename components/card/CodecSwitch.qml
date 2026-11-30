import QtQuick
import qs.Common
import qs.Widgets

// The headset's codecs on the card (A2DP only, while connected): the one in
// use is lit, a click on another switches to it. The switch itself runs in
// the daemon (CodecSwitcher), so a card closed in the middle does not lose
// the resume of the players. Offered only when the headset offers two codecs
// or more; the cards are listed once each time the card shows an A2DP
// headset, nothing runs otherwise. The card decides where it is visible.
Column {
    id: codecs
    readonly property PaperColors paper: PaperColors {}

    // CodecSwitcher (the daemon's), null on a surface without one
    property var switcher: null
    // The connected device, "" otherwise
    property string address: ""
    // The card is on screen
    property bool shown: false

    // An output not in a call (HSP/HFP, the test Together.inCall makes): only
    // then are the cards worth listing
    readonly property var _sink: switcher && address !== "" ? switcher.route?.known(address)?.sink ?? null : null
    readonly property bool _audio: !!_sink && !/head-?unit|hfp|hsp/i.test(_sink.properties?.["api.bluez5.profile"] ?? "")
    // Mid-switch the output is away: the chips stay, dimmed
    readonly property bool busy: !!switcher && address !== "" && switcher.switching === address
    readonly property var offer: _audio || busy ? switcher.offerFor(address) : null
    readonly property string note: switcher && address !== "" && switcher.note.address === address ? switcher.note.text : ""

    readonly property bool offered: shown && (!!offer || note !== "")
    spacing: Theme.spacingXS

    readonly property bool _asking: shown && _audio
    on_AskingChanged: _ask()
    Component.onCompleted: _ask()
    function _ask() {
        if (_asking)
            switcher.list();
    }

    StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: !!codecs.offer
        text: codecs.busy ? "Switching codec..." : "Codec"
        color: codecs.paper.fg(0.42)
        font.pixelSize: Theme.fontSizeSmall
    }

    Flow {
        id: chips
        objectName: "codecChips" // found by the tests
        // One line is centered; the layout never depends on x
        width: parent.width
        x: Math.max(0, (parent.width - childrenRect.width) / 2)
        spacing: Theme.spacingXS
        opacity: codecs.busy ? 0.5 : 1

        Repeater {
            model: codecs.offer ? codecs.offer.options : []
            Rectangle {
                id: chip
                required property var modelData
                width: chipText.implicitWidth + 20
                height: 26
                radius: 13
                color: modelData.active ? Theme.withAlpha(Theme.primary, 0.22) : codecs.paper.fg(area.containsMouse ? 0.09 : 0.05)
                border.width: modelData.active ? 1 : 0
                border.color: Theme.withAlpha(Theme.primary, 0.5)

                StyledText {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData.label + (chip.modelData.detail ? " · " + chip.modelData.detail : "")
                    color: chip.modelData.active ? codecs.paper.ink : codecs.paper.fg(0.7)
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: chip.modelData.active ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    enabled: !chip.modelData.active && !codecs.busy
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: codecs.switcher.switchTo(codecs.address, chip.modelData.profile)
                }
            }
        }
    }

    StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
        text: codecs.note
        wrapMode: Text.Wrap
        color: codecs.paper.fg(0.42)
        font.pixelSize: Theme.fontSizeSmall
    }
}
