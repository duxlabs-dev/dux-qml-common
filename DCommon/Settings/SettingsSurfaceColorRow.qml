import QtQuick
import qs.DCommon.Common
import "../Common/Surface.js" as Surface

// The app owns the custom color editor, so Custom only asks for it
SettingsDropdownRow {
    id: root

    property string currentMode: "default"
    property string customColor: ""
    property color defaultColor: Style.cardSurface

    readonly property var modes: ["default", "s", "sc", "sch", "schh", "inverseSurface", "primaryContainer", "secondaryContainer", "tertiaryContainer", "custom"]

    signal modeSelected(string mode)
    signal customColorRequested

    options: [I18n.tr("Default", "surface color option"), I18n.tr("Surface", "surface color option"), I18n.tr("Surface Container", "surface color option"), I18n.tr("Surface High", "surface color option"), I18n.tr("Surface Highest", "surface color option"), I18n.tr("Inverse Surface", "surface color option"), I18n.tr("Primary Container", "surface color option"), I18n.tr("Secondary Container", "surface color option"), I18n.tr("Tertiary Container", "surface color option"), I18n.tr("Custom", "surface color option")]
    optionValues: modes
    optionColorMap: {
        const map = {};
        for (const mode of modes)
            map[mode] = Surface.roleColor(Style, mode, customColor, defaultColor);
        return map;
    }
    currentValue: currentMode
    dropdownWidth: 220
    onValueChanged: value => {
        if (value !== "custom") {
            modeSelected(value);
            return;
        }
        // Stays on the stored mode until the editor applies a color
        resync();
        customColorRequested();
    }
}
