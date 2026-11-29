import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
// Not "as Text": that would hide the Text type and its enums
import "../common/Text.js" as Clean

// The last 7 days of each device's discharges, as the daemon publishes them
// ("batteryHistory", BatteryWatch): one small chart per device, a line from
// the level a discharge started at to the level it ended at, and how long a
// full charge lasts once three discharges are known. Read only: the daemon is
// the history file's only writer, so this never opens it. Static: each chart
// paints when the history or its size changes, nothing runs in between.
Column {
    id: row

    // The settings page this row sits in: it words the row (as the index
    // does, so a search matches what is shown) and says if a search keeps it
    required property var owner
    // Read by CategoryPage.light() and by the index test
    readonly property string settingKey: "batteryHistory"

    readonly property var history: PluginService.globalVars["orbitBluetooth"]?.batteryHistory ?? ({})
    readonly property var addresses: Object.keys(history).sort((a, b) => String(history[a].name).localeCompare(String(history[b].name)))
    readonly property real day: 24 * 3600 * 1000

    // "Lasts about 12 h on a full charge", in days past two of them
    function lasts(hours) {
        return "Lasts about " + (hours >= 48 ? Math.round(hours / 24) + " days" : Math.max(1, Math.round(hours)) + " h") + " on a full charge";
    }

    width: parent ? parent.width : 0
    spacing: Theme.spacingS

    StyledText {
        text: row.owner.label(row.settingKey)
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Medium
        color: Theme.surfaceText
    }
    StyledText {
        width: parent.width
        text: row.owner.help(row.settingKey)
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
    }
    StyledText {
        width: parent.width
        visible: row.addresses.length === 0
        text: "Nothing yet: Orbit learns while a device runs on its battery"
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.fontSizeSmall
        font.italic: true
        color: Theme.surfaceVariantText
    }

    Repeater {
        model: row.addresses

        delegate: Column {
            id: device
            required property string modelData
            readonly property var entry: row.history[modelData] ?? ({})

            width: row.width
            spacing: Theme.spacingXS

            // The summary wraps under itself on a narrow page, never over the chart
            Item {
                width: parent.width
                height: Math.max(name.implicitHeight, summary.implicitHeight)

                StyledText {
                    id: name
                    width: Math.min(implicitWidth, parent.width * 0.45)
                    // A device's name comes from the device: shown, never read as markup
                    text: Clean.line(device.entry.name) || "Bluetooth device"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeMedium
                    color: Theme.surfaceText
                }
                StyledText {
                    id: summary
                    anchors.right: parent.right
                    anchors.left: name.right
                    anchors.leftMargin: Theme.spacingM
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.WordWrap
                    text: device.entry.hours > 0 ? row.lasts(device.entry.hours) : "Learning: " + (device.entry.usable || 0) + " of 3 discharges measured"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }

            Canvas {
                id: chart
                Accessible.ignored: true
                width: parent.width
                height: 64
                renderStrategy: Canvas.Cooperative
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                // A theme or accent switch repaints an open page
                readonly property color ink: Theme.surfaceVariantText
                readonly property color accent: Theme.primary
                onInkChanged: requestPaint()
                onAccentChanged: requestPaint()

                Connections {
                    target: device
                    function onEntryChanged() {
                        chart.requestPaint();
                    }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    if (width <= 0)
                        return;
                    const now = Date.now(), t0 = now - 7 * row.day;
                    const labels = 14;
                    const h = height - labels;
                    const X = t => (Math.max(t0, Math.min(now, t)) - t0) / (now - t0) * width;
                    const Y = v => 2 + (100 - v) / 100 * (h - 4);
                    const ink = chart.ink;
                    const c = chart.accent;

                    // The days: a faint line at each local midnight, the
                    // day's initial under the middle of its column
                    ctx.font = Math.max(9, Theme.fontSizeSmall - 2) + "px \"" + Theme.fontFamily + "\"";
                    ctx.textAlign = "center";
                    ctx.fillStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.7);
                    ctx.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.15);
                    ctx.lineWidth = 1;
                    const midnight = new Date(now);
                    midnight.setHours(0, 0, 0, 0);
                    for (let m = midnight.getTime(); m > t0 - row.day; m -= row.day) {
                        if (m > t0) {
                            ctx.beginPath();
                            ctx.moveTo(Math.round(X(m)) + 0.5, 0);
                            ctx.lineTo(Math.round(X(m)) + 0.5, h);
                            ctx.stroke();
                        }
                        const mid = (X(Math.max(t0, m)) + X(Math.min(now, m + row.day))) / 2;
                        if (X(Math.min(now, m + row.day)) - X(Math.max(t0, m)) > 12)
                            ctx.fillText(Qt.locale().dayName(new Date(m).getDay(), Locale.NarrowFormat), mid, height - 2);
                    }
                    ctx.beginPath();
                    ctx.moveTo(0, h + 0.5);
                    ctx.lineTo(width, h + 0.5);
                    ctx.stroke();

                    // Each discharge: its line, and a soft fill down to the axis
                    for (const s of device.entry.week || []) {
                        const x0 = X(s.start), x1 = Math.max(x0 + 1, X(s.end));
                        ctx.beginPath();
                        ctx.moveTo(x0, h);
                        ctx.lineTo(x0, Y(s.from));
                        ctx.lineTo(x1, Y(s.to));
                        ctx.lineTo(x1, h);
                        ctx.closePath();
                        const g = ctx.createLinearGradient(0, 0, 0, h);
                        g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.22));
                        g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
                        ctx.fillStyle = g;
                        ctx.fill();
                        ctx.beginPath();
                        ctx.moveTo(x0, Y(s.from));
                        ctx.lineTo(x1, Y(s.to));
                        ctx.lineWidth = 1.6;
                        ctx.strokeStyle = c;
                        ctx.stroke();
                    }
                }
            }
        }
    }
}
