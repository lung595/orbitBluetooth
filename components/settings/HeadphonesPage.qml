import QtQuick
import qs.Modules.Plugins

// Noise control, the headset link and the wearing sensor.
CategoryPage {
    id: page
    category: "headphones"

    // --- Headphones --------------------------------------------------------------

    ToggleSetting {
        settingKey: "ancEnabled"
        visible: page.shown("ancEnabled")
        label: page.label("ancEnabled")
        description: page.help("ancEnabled")
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "wearPause"
        visible: page.shown("wearPause")
        label: page.label("wearPause")
        description: page.help("wearPause")
        defaultValue: true
    }

    // Folded under "Advanced"
    advanced: [
        SelectionSetting {
            settingKey: "ancEngine"
            visible: page.shown("ancEngine")
            label: page.label("ancEngine")
            description: page.help("ancEngine")
            options: [
                {
                    label: "On demand",
                    value: "demand"
                },
                {
                    label: "Always connected",
                    value: "live"
                }
            ]
            defaultValue: "demand"
        },
        BatteryPill {
            forKey: "ancEngine"
            visible: page.shown("ancEngine")
        },
        ToggleSetting {
            settingKey: "ancChatOff"
            visible: page.shown("ancChatOff")
            label: page.label("ancChatOff")
            description: page.help("ancChatOff")
            defaultValue: true
        }
    ]
}
