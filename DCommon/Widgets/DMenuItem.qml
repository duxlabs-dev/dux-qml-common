pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

StyledButton {
    id: root

    property string iconName: ""
    property string appIcon: ""
    property bool submenu: false
    property bool danger: false
    property bool highlighted: false
    property string shortcutText: ""
    property string trailingIconName: ""
    // whether each edge ends the menu, ends a section or meets another row
    property int topEdge: DMenuRows.Inner
    property int bottomEdge: DMenuRows.Inner
    property real topRadius: rowContainer?.radiusFor(topEdge) ?? Style.cornerRadiusS
    property real bottomRadius: rowContainer?.radiusFor(bottomEdge) ?? Style.cornerRadiusS

    readonly property bool hasLeadingIcon: appIcon !== "" || iconName !== ""
    readonly property bool hasTrailingIcon: trailingIconName !== "" || submenu || checked

    readonly property DMenuRows rowContainer: {
        for (let item = parent; item; item = item.parent) {
            if (item instanceof DMenuRows)
                return item;
        }
        return null;
    }

    readonly property color contentColor: {
        if (!enabled)
            return Style.onSurface_38;
        return danger ? Style.error : Style.surfaceText;
    }
    readonly property color iconColor: {
        if (!enabled)
            return Style.onSurface_38;
        return danger ? Style.error : Style.surfaceVariantText;
    }

    width: parent?.width ?? 0
    implicitWidth: Math.ceil(Style.spacingM * 2 + (hasLeadingIcon ? Style.menuItemIconSize + Style.spacingM : 0) + label.implicitWidth + (hasTrailingIcon ? Style.menuItemIconSize + Style.spacingM : 0) + (shortcutText !== "" ? hint.implicitWidth + Style.spacingM : 0))
    implicitHeight: Style.menuRowHeight
    topLeftRadius: topRadius
    topRightRadius: topRadius
    bottomLeftRadius: bottomRadius
    bottomRightRadius: bottomRadius
    color: "transparent"

    onRowContainerChanged: rowContainer?.scheduleEdges()
    onVisibleChanged: rowContainer?.scheduleEdges()
    onImplicitWidthChanged: rowContainer?.scheduleEdges()

    StateLayer {
        control: root
        disabled: !root.enabled
        hovered: root.hovered || root.highlighted
        stateColor: root.contentColor
    }

    FocusRing {
        visible: root.visualFocus
        anchors.margins: Style.focusRingWidth / 2
        topLeftRadius: Math.max(0, root.topRadius - Style.focusRingWidth / 2)
        topRightRadius: Math.max(0, root.topRadius - Style.focusRingWidth / 2)
        bottomLeftRadius: Math.max(0, root.bottomRadius - Style.focusRingWidth / 2)
        bottomRightRadius: Math.max(0, root.bottomRadius - Style.focusRingWidth / 2)
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: Style.spacingM
        anchors.rightMargin: Style.spacingM
        spacing: Style.spacingM

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            width: Style.menuItemIconSize
            height: Style.menuItemIconSize
            active: root.appIcon !== ""
            visible: active
            sourceComponent: AppIconRenderer {
                iconValue: root.appIcon
                iconSize: Style.menuItemIconSize
                iconColor: root.iconColor
                fallbackText: root.text.charAt(0).toUpperCase()
            }
        }

        DIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.appIcon === "" && root.iconName !== ""
            name: root.iconName
            size: Style.menuItemIconSize
            color: root.iconColor
        }

        StyledText {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (root.hasLeadingIcon ? Style.menuItemIconSize + parent.spacing : 0) - (root.hasTrailingIcon ? Style.menuItemIconSize + Style.spacingM : 0) - (hint.visible ? hint.implicitWidth + Style.spacingM : 0)
            text: root.text
            color: root.contentColor
            font.pixelSize: Style.fontSizeMedium
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
        }
    }

    StyledText {
        id: hint

        anchors.right: parent.right
        anchors.rightMargin: Style.spacingM + (root.hasTrailingIcon ? Style.menuItemIconSize + Style.spacingM : 0)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.shortcutText !== ""
        text: root.shortcutText
        color: root.iconColor
        font.pixelSize: Style.fontSizeSmall
        wrapMode: Text.NoWrap
    }

    DIcon {
        anchors.right: parent.right
        anchors.rightMargin: Style.spacingM
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasTrailingIcon
        name: root.trailingIconName || (root.submenu ? (I18n.isRtl ? "chevron_left" : "chevron_right") : "check")
        size: Style.menuItemIconSize
        color: root.submenu || root.trailingIconName !== "" ? root.iconColor : Style.primary
    }
}
