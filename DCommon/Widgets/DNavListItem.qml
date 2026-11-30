import QtQuick
import qs.DCommon.Common

// A navigation row: a tonal icon badge, a title, a short supporting line and an optional trailing count.
DListItem {
    id: root

    property string iconName: ""
    property string title: ""
    property string subtitle: ""
    // An Accents slot ("blue", "green", ...); empty tints the badge with primary.
    property string accent: ""
    property int count: -1

    readonly property var accentPair: Style.accent(accent)

    implicitHeight: Math.max(Style.listItemHeight, textColumn.implicitHeight + Style.spacingS * 2)
    Accessible.name: title
    Accessible.description: subtitle

    Rectangle {
        id: badge

        anchors.left: parent.left
        anchors.leftMargin: Style.spacingL
        anchors.verticalCenter: parent.verticalCenter
        width: Style.avatarSize
        height: Style.avatarSize
        radius: Style.fullRadius(width, height)
        color: !root.enabled ? Style.onSurface_12 : root.accentPair?.container ?? Style.withAlpha(Style.primary, Style.tonalTintAlpha)

        DIcon {
            anchors.centerIn: parent
            name: root.iconName
            size: Style.iconSizeMedium
            color: !root.enabled ? Style.onSurface_38 : root.accentPair?.onContainer ?? Style.primary
        }
    }

    StyledText {
        id: countLabel

        anchors.right: parent.right
        anchors.rightMargin: Style.spacingL
        anchors.verticalCenter: parent.verticalCenter
        visible: root.count > 0
        text: root.count
        color: !root.enabled ? Style.onSurface_38 : root.isSelected ? Style.accentOnSelectedContainer : Style.primary
        font.pixelSize: Style.fontSizeSmall
        font.weight: Style.fontWeightMedium
    }

    Column {
        id: textColumn

        anchors.left: badge.right
        anchors.leftMargin: Style.spacingM
        anchors.right: countLabel.visible ? countLabel.left : parent.right
        anchors.rightMargin: countLabel.visible ? Style.spacingM : Style.spacingL
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spacingXXS

        StyledText {
            width: parent.width
            text: root.title
            color: root.contentColor
            font.pixelSize: Style.fontSizeMedium
            font.weight: Style.fontWeightMedium
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: root.subtitle
            color: root.supportingContentColor
            font.pixelSize: Style.fontSizeSmall
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
        }
    }
}
