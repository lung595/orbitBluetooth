import QtQuick
import qs.Modules.Plugins

// Battery life and Orbit's notifications: the low-battery warning, the
// connection popups and the last 7 days of discharges. Nothing here costs
// battery: the daemon only reacts to the levels BlueZ and UPower report.
CategoryPage {
    id: page
    category: "battery"

    SelectionSetting {
        settingKey: "lowBattery"
        visible: page.shown("lowBattery")
        label: page.label("lowBattery")
        description: page.help("lowBattery")
        options: [
            {
                label: "Off",
                value: "off"
            },
            {
                label: "10 %",
                value: "10"
            },
            {
                label: "15 %",
                value: "15"
            },
            {
                label: "20 %",
                value: "20"
            },
            {
                label: "30 %",
                value: "30"
            }
        ]
        defaultValue: "15"
    }

    ToggleSetting {
        settingKey: "notifyConnections"
        visible: page.shown("notifyConnections")
        label: page.label("notifyConnections")
        description: page.help("notifyConnections")
        defaultValue: true
    }

    BatteryWeek {
        owner: page
        visible: page.shown("batteryHistory")
    }
}
