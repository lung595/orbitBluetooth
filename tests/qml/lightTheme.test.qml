import QtQuick
import qs.Common
import "components/scene"

// Test of the light theme: Orbit keeps its night sky whatever the DMS theme,
// so with Theme.isLightMode on the sky colours stay the same, the accents are
// lifted to read on it, and a device's glyph (dark ink on a white disc) keeps
// a readable contrast. Run with tests/qml/run.sh.
Item {
    id: h

    NightColors {
        id: night
    }
    Tally {
        id: tally
    }

    // WCAG contrast ratio of two opaque colours
    function lum(c) {
        const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }
    function contrast(a, b) {
        const x = lum(a), y = lum(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }

    Component.onCompleted: {
        const sky = String(night.sky), deep = String(night.skyDeep);
        const dark = Theme.primary;
        // A light theme's accent is dark, made for light surfaces (stock Green, light)
        Theme.primary = "#4C6700";
        Theme.isLightMode = true;
        tally.check("the sky stays the night sky", String(night.sky), sky);
        tally.check("and so does its deep end", String(night.skyDeep), deep);
        tally.check("the bodies turn white discs", night.whiteBodies, true);
        tally.check("the accent is lifted to read on the sky", night.primary.hslLightness >= 0.74, true);
        tally.check("the lifted accent reads on the sky", contrast(night.primary, night.sky) >= 4.5, true);
        tally.check("a glyph reads on its white disc", contrast(night.connectedInk, night.connectedFill) >= 3, true);
        Theme.isLightMode = false;
        Theme.primary = dark;
        tally.check("back to dark: the accent is the theme's own", String(night.primary), String(Theme.primary));
        tally.finish();
    }
}
