import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

Rectangle {
    id: root

    property string iconName: ""
    property string title: ""
    property string hint: ""
    property string accent: ""
    property bool active: false
    // The keyboard cursor of a search field that keeps the focus itself
    property bool highlighted: false
    property bool highlightRing: false
    property bool pointerFocused: false

    signal clicked(bool keyboard)

    readonly property bool hovered: mouseArea.containsMouse

    function focusFromPointer() {
        pointerFocused = true;
        forceActiveFocus(Qt.MouseFocusReason);
    }

    onActiveFocusChanged: {
        if (!activeFocus)
            pointerFocused = false;
    }

    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: hint
    Accessible.onPressAction: clicked(true)

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.clicked(true);
            event.accepted = true;
            break;
        }
    }

    readonly property var accentPair: Style.accent(accent)
    readonly property color badgeColor: SettingsMetrics.navIconBadges ? accentPair?.container ?? Style.withAlpha(Style.primary, Style.tonalTintAlpha) : "transparent"
    readonly property color glyphColor: {
        if (SettingsMetrics.navIconBadges)
            return accentPair?.onContainer ?? Style.primary;
        return active ? Style.onSelectedContainer : Style.primary;
    }
    property bool isFirstInGroup: true
    property bool isLastInGroup: true
    property real topRadius: (active && Style.shapeMorph) || isFirstInGroup ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
    property real bottomRadius: (active && Style.shapeMorph) || isLastInGroup ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius

    Behavior on topRadius {
        NumberAnimation {
            duration: Style.expressiveDurations.expressiveFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
        }
    }

    Behavior on bottomRadius {
        NumberAnimation {
            duration: Style.expressiveDurations.expressiveFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
        }
    }

    width: parent?.width ?? 0
    height: Math.max(SettingsMetrics.navItemMinHeight, textColumn.implicitHeight + Style.spacingS * 2)
    topLeftRadius: topRadius
    topRightRadius: topRadius
    bottomLeftRadius: bottomRadius
    bottomRightRadius: bottomRadius
    color: active ? Style.selectedContainer : SettingsMetrics.rowColor
    border.width: SettingsMetrics.groupEdgeWidth
    border.color: Style.outlineMedium

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.spacingL
        anchors.rightMargin: Style.spacingL
        height: Style.dividerWidth
        visible: SettingsMetrics.continuousGroups && !root.isFirstInGroup && !root.active
        color: SettingsMetrics.groupDividerColor
    }

    Behavior on color {
        ColorAnimation {
            duration: SettingsMetrics.fadeDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Style.expressiveCurves.expressiveEffects
        }
    }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        bottomLeftRadius: root.bottomRadius
        bottomRightRadius: root.bottomRadius
        color: Style.surfaceText
        opacity: mouseArea.pressed ? Style.stateLayerPressed : focusRing.visible || root.highlighted ? Style.stateLayerFocus : (mouseArea.containsMouse ? Style.stateLayerHover : 0)

        Behavior on opacity {
            NumberAnimation {
                duration: SettingsMetrics.fadeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }
    }

    DRipple {
        id: ripple
        rippleColor: Style.surfaceText
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        bottomLeftRadius: root.bottomRadius
        bottomRightRadius: root.bottomRadius
    }

    Rectangle {
        id: iconCircle
        width: SettingsMetrics.navIconSize
        height: SettingsMetrics.navIconSize
        radius: Style.fullRadius(width, height)
        anchors.left: parent.left
        anchors.leftMargin: Style.spacingL
        anchors.verticalCenter: parent.verticalCenter
        color: root.badgeColor

        Behavior on color {
            ColorAnimation {
                duration: SettingsMetrics.fadeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }

        DIcon {
            anchors.centerIn: parent
            name: root.iconName
            size: Style.iconSizeMedium
            color: root.glyphColor
            filled: root.active
        }
    }

    Column {
        id: textColumn
        anchors.left: iconCircle.right
        anchors.leftMargin: Style.spacingM
        anchors.right: parent.right
        anchors.rightMargin: Style.spacingL
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spacingXXS

        StyledText {
            width: parent.width
            text: root.title
            font.pixelSize: Style.fontSizeMedium
            font.weight: Style.fontWeightMedium
            color: root.active ? Style.onSelectedContainer : Style.surfaceText
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
        }

        StyledText {
            width: parent.width
            text: root.hint
            font.pixelSize: Style.fontSizeSmall
            color: root.active ? Style.onSelectedContainer : Style.surfaceVariantText
            wrapMode: Text.WordWrap
            visible: root.hint !== ""
            horizontalAlignment: Text.AlignLeft
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => {
            root.focusFromPointer();
            ripple.trigger(mouse.x, mouse.y);
        }
        onClicked: root.clicked(false)
    }

    FocusRing {
        id: focusRing
        visible: (root.activeFocus && !root.pointerFocused) || (root.highlighted && root.highlightRing)
        anchors.margins: Style.focusRingWidth / 2
        topLeftRadius: Math.max(0, root.topRadius - Style.focusRingWidth / 2)
        topRightRadius: topLeftRadius
        bottomLeftRadius: Math.max(0, root.bottomRadius - Style.focusRingWidth / 2)
        bottomRightRadius: bottomLeftRadius
    }
}
