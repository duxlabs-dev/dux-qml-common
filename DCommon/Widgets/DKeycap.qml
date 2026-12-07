import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

Rectangle {
    id: root

    property alias text: label.text
    property alias reserveText: label.reserveText
    property alias textColor: label.color

    implicitWidth: Math.max(Math.ceil(label.reservedWidth) + Style.spacingS * 2, implicitHeight)
    implicitHeight: Math.round(label.font.pixelSize * 2)
    radius: Style.cornerRadiusS
    color: Style.chipSurfaceNested

    NumericText {
        id: label
        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Style.fontSizeSmall
        font.weight: Style.fontWeightMedium
        color: Style.surfaceText
    }
}
