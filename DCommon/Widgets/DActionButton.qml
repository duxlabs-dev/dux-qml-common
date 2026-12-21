import QtQuick
import qs.DCommon.Common
import "../Common/Contrast.js" as Contrast

StyledButton {
    id: root

    // ripples on Enter; a pointer press morphs the corners
    property bool pressFeedback: true
    // set while a drag owns the press
    property bool pressCancelled: false

    property string iconName: ""
    property int iconSize: Style.iconSizeMedium
    property color iconColor: Style.onSurfaceVariant
    property bool iconFilled: false
    property color backgroundColor: "transparent"
    property color stateColor: iconColor
    property real stateLayerInset: 0
    property color focusRingColor: backgroundColor.a === 0 || Contrast.ratio(Style.focusRingColor, backgroundColor) >= 3 ? Style.focusRingColor : iconColor
    property bool circular: true
    property int buttonSize: Style.buttonHeightXS
    property int cursorShape: Qt.PointingHandCursor
    property var tooltipText: null
    property string tooltipSide: "bottom"
    property int shapeDuration: Style.expressiveDurations.expressiveEffects
    property var shapeCurve: Style.expressiveCurves.expressiveEffects
    property int stateDuration: Style.expressiveDurations.expressiveFastEffects
    property var stateCurve: Style.expressiveCurves.expressiveFastEffects

    signal entered
    signal exited

    function showTooltip() {
        stateLayer.showTooltip();
    }

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: Style.buttonRadius(width - 2 * stateLayerInset, height - 2 * stateLayerInset, buttonSize, pressed && !pressCancelled, circular) + stateLayerInset
    color: enabled || backgroundColor.a === 0 ? backgroundColor : Style.onSurface_10
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText || iconName

    Behavior on radius {
        // A hidden button takes its size without a morph, so a surface opens with its buttons in shape.
        enabled: root.visible && !Style.reduceMotion
        DAnim {
            duration: root.shapeDuration
            easing.bezierCurve: root.shapeCurve
        }
    }

    FocusRing {
        visible: root.visualFocus
        border.color: root.focusRingColor
        anchors.margins: root.stateLayerInset + Style.focusRingWidth / 2
        radius: Math.max(0, parent.radius - root.stateLayerInset - Style.focusRingWidth / 2)
    }

    DIcon {
        anchors.centerIn: parent
        name: root.iconName
        size: root.iconSize
        filled: root.iconFilled
        color: root.enabled ? root.iconColor : Style.onSurface_38
    }

    StateLayer {
        id: stateLayer
        anchors.margins: root.stateLayerInset
        cornerRadius: Math.max(0, root.radius - root.stateLayerInset)
        topLeftRadius: Math.max(0, root.topLeftRadius - root.stateLayerInset)
        topRightRadius: Math.max(0, root.topRightRadius - root.stateLayerInset)
        bottomLeftRadius: Math.max(0, root.bottomLeftRadius - root.stateLayerInset)
        bottomRightRadius: Math.max(0, root.bottomRightRadius - root.stateLayerInset)
        control: root
        disabled: !root.enabled
        enabledCursorShape: root.cursorShape
        stateColor: root.stateColor
        transitionDuration: root.stateDuration
        transitionCurve: root.stateCurve
        onEntered: root.entered()
        onExited: root.exited()
        tooltipText: root.tooltipText
        tooltipSide: root.tooltipSide
    }

    DPressFeedback {
        control: root
        active: root.pressFeedback
        cancelled: root.pressCancelled
        depth: 0
        rippleColor: root.stateColor
    }
}
