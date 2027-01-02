import QtQuick
import qs.DCommon.Common

StyledButton {
    id: root

    property string iconName: ""
    property string trailingIconName: ""
    property string tooltip: ""
    property bool selected: false
    property bool showCheck: true
    property real chipPadding: Style.spacingL
    property real chipRadius: Style.cornerRadiusM

    readonly property color contentColor: {
        if (!enabled)
            return Style.onSurface_38;
        return selected ? Style.onSecondaryContainer : Style.onSurfaceVariant;
    }
    readonly property bool hasCheck: showCheck && selected
    readonly property bool hasLeadingIcon: hasCheck || iconName !== ""
    readonly property real leadingPadding: hasLeadingIcon ? chipPadding * 0.5 : chipPadding
    readonly property real trailingPadding: trailingIconName !== "" ? chipPadding * 0.5 : chipPadding

    implicitWidth: contentRow.implicitWidth + leadingPadding + trailingPadding
    implicitHeight: Style.buttonHeightXS
    radius: {
        if (down && Style.shapeMorph)
            return Style.cornerRadiusS;
        if (selected && Style.pillControls)
            return Style.fullRadius(width, height);
        return chipRadius;
    }
    color: {
        if (!selected)
            return "transparent";
        return enabled ? Style.secondaryContainer : Style.onSurface_12;
    }
    border.width: selected ? 0 : Style.outlineWidth
    border.color: enabled ? Style.outlineVariant : Style.onSurface_10
    Accessible.name: text
    Accessible.description: tooltip

    Behavior on radius {
        enabled: !Style.reduceMotion
        DAnim {
            duration: Style.expressiveDurations.expressiveFastSpatial
            easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
        }
    }

    Behavior on color {
        DColorAnim {
            duration: Style.expressiveDurations.expressiveEffects
            easing.bezierCurve: Style.expressiveCurves.expressiveEffects
        }
    }

    FocusRing {
        visible: root.visualFocus
    }

    StateLayer {
        control: root
        disabled: !root.enabled
        stateColor: root.contentColor
        tooltipText: root.tooltip || null
        transitionDuration: Style.expressiveDurations.expressiveEffects
        transitionCurve: Style.expressiveCurves.expressiveEffects
    }

    Row {
        id: contentRow
        anchors.left: parent.left
        anchors.leftMargin: root.leadingPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spacingXS

        DIcon {
            name: root.hasCheck ? "check" : root.iconName
            size: Style.chipIconSize
            anchors.verticalCenter: parent.verticalCenter
            color: root.contentColor
            filled: root.selected && !root.hasCheck
            visible: root.hasLeadingIcon
        }

        StyledText {
            text: root.text
            font.pixelSize: Style.fontSizeSmall
            font.weight: Style.fontWeightMedium
            color: root.contentColor
            anchors.verticalCenter: parent.verticalCenter
        }

        DIcon {
            name: root.trailingIconName
            size: Style.chipIconSize
            anchors.verticalCenter: parent.verticalCenter
            color: root.contentColor
            visible: root.trailingIconName !== ""
        }
    }
}
