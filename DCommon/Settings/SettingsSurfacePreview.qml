import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

// The surface roles nested as they are drawn, so a change to one reads against the others
Item {
    id: root

    component Layer: Rectangle {
        id: layer

        property string label: ""
        default property alias content: body.data

        width: parent?.width ?? 0
        height: body.y + body.height + Style.spacingM

        StyledText {
            id: caption
            x: Style.spacingM
            y: Style.spacingM
            text: layer.label
            font.pixelSize: Style.fontSizeSmall
            font.weight: Style.fontWeightMedium
            color: Style.surfaceText
        }

        Column {
            id: body
            x: Style.spacingM
            y: caption.y + caption.height + Style.spacingS
            width: parent.width - Style.spacingM * 2
        }
    }

    width: parent?.width ?? 0
    height: host.height

    Layer {
        id: host
        label: I18n.tr("Host", "surface role")
        color: Style.hostSurface
        radius: Style.cornerRadiusL
        border.width: Style.layerOutlineWidth
        border.color: Style.withAlpha(Style.outline, Style.layerOutlineOpacity)

        Layer {
            label: I18n.tr("Cards", "surface role")
            color: Style.cardSurface
            radius: Style.cornerRadiusM
            border.width: Style.layerOutlineWidth
            border.color: Style.outlineMedium

            Layer {
                label: I18n.tr("Chip", "surface role")
                color: Style.chipSurface
                radius: Style.cornerRadiusS

                Column {
                    width: parent.width
                    spacing: Style.spacingS

                    Rectangle {
                        width: parent.width
                        height: nestedLabel.height + Style.spacingM * 2
                        color: Style.chipSurfaceNested
                        radius: Style.cornerRadiusXS

                        StyledText {
                            id: nestedLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Nested chip", "surface role")
                            font.pixelSize: Style.fontSizeSmall
                            font.weight: Style.fontWeightMedium
                            color: Style.surfaceText
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: tooltipLabel.implicitWidth + Style.spacingM * 2
                        height: tooltipLabel.implicitHeight + Style.spacingS * 2
                        color: Style.tooltipSurface
                        radius: Style.cornerRadiusXS

                        StyledText {
                            id: tooltipLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Tooltip", "surface role")
                            font.pixelSize: Style.fontSizeSmall
                            color: Style.tooltipText
                        }
                    }
                }
            }
        }
    }
}
