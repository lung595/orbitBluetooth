import QtQuick
import qs.Modules.Plugins

// When Orbit looks for new devices.
CategoryPage {
    id: page
    category: "scanning"

    // --- Scanning ----------------------------------------------------------------

    ToggleSetting {
        settingKey: "autoScan"
        visible: page.shown("autoScan")
        label: page.label("autoScan")
        description: page.help("autoScan")
        defaultValue: true
    }

    BatteryPill {
        forKey: "autoScan"
        visible: page.shown("autoScan")
    }

    ToggleSetting {
        settingKey: "offerNew"
        visible: page.shown("offerNew")
        label: page.label("offerNew")
        description: page.help("offerNew")
        defaultValue: true
    }
}
