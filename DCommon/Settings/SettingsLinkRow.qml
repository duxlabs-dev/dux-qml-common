import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

SettingsRow {
    id: root

    property string url: ""
    property var opener: url => Qt.openUrlExternally(url)

    resetKeys: []
    clickable: url !== ""
    onClicked: opener(url)

    DIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: "open_in_new"
        size: Style.iconSize
        color: root.supportingContentColor
    }
}
