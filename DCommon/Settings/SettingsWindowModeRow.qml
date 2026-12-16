import QtQuick
import qs.DCommon.Common

SettingsButtonGroupRow {
    text: I18n.tr("Open settings in", "setting label choosing whether settings open inside the app window or in their own window")
    settingKey: "settingsWindow"
    keywords: I18n.tr("inline popout separate window", "settings search keywords, space separated, add synonyms in your language")
    model: [I18n.tr("Inline", "settings location option showing settings inside the app window"), I18n.tr("Separate window", "settings location option opening settings in their own window")]
    values: ["inline", "window"]
    fallbackValue: "window"
}
