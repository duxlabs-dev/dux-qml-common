import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

SettingsRow {
    id: root

    property string text: ""
    property string severity: "warning"
    property string noteIconName: severity
    property bool monospace: false
    property real maxHeight: 0
    readonly property color tint: {
        switch (severity) {
        case "error":
            return Style.error;
        case "info":
            return Style.onSurfaceVariant;
        default:
            return Style.warning;
        }
    }

    readonly property color noteBackground: {
        switch (severity) {
        case "error":
            return Style.errorHover;
        case "info":
            return Style.controlSurface;
        default:
            return Style.warningHover;
        }
    }

    paintBackground: false
    paddingH: inGroup ? SettingsMetrics.rowPaddingH : 0
    paddingV: inGroup ? SettingsMetrics.rowPaddingV : 0

    body: Rectangle {
        readonly property real naturalHeight: noteRow.implicitHeight + Style.spacingS * 2

        width: parent.width
        height: root.maxHeight > 0 ? Math.min(root.maxHeight, naturalHeight) : naturalHeight
        radius: Style.cornerRadius
        color: root.noteBackground

        DFlickable {
            anchors.fill: parent
            anchors.margins: Style.spacingS
            contentHeight: noteRow.implicitHeight
            interactive: contentHeight > height
            wheelEnabled: interactive
            clip: interactive

            Row {
                id: noteRow
                width: parent.width
                spacing: Style.spacingS

                DIcon {
                    visible: root.noteIconName !== ""
                    name: root.noteIconName
                    size: Style.iconSizeSmall
                    color: root.tint
                    anchors.verticalCenter: parent.verticalCenter
                }

                StyledText {
                    width: root.noteIconName !== "" ? parent.width - parent.spacing - Style.iconSizeSmall : parent.width
                    text: root.text
                    font.pixelSize: Style.fontSizeSmall
                    isMonospace: root.monospace
                    color: root.severity === "info" ? root.tint : Style.surfaceText
                    wrapMode: root.monospace ? Text.Wrap : Text.WordWrap
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
