pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// A divider between two panes, side by side (Qt.Horizontal) or stacked (Qt.Vertical). It only reports
// the drag; the owner sizes the panes. `moved` carries the offset from the press point, positive toward
// the end pane (mirrored under RTL), so a pane clamped at its minimum stays in step with the pointer.
Item {
    id: root

    property int orientation: Qt.Horizontal
    property real thickness: Style.spacingM
    property real lineWidth: Style.dividerWidth
    property color lineColor: Style.outlineVariant
    property color stateColor: Style.surfaceText
    property real handleLength: Style.iconSizeLarge
    property real keyStep: Style.spacingXL
    readonly property bool vertical: orientation === Qt.Vertical
    readonly property bool dragging: grip.dragging
    readonly property bool engaged: grip.containsMouse || grip.pressed || activeFocus

    signal started
    signal moved(real offset)
    signal finished
    signal canceled
    signal stepped(real delta)
    signal reset

    implicitWidth: vertical ? 0 : thickness
    implicitHeight: vertical ? thickness : 0
    activeFocusOnTab: true
    Accessible.role: Accessible.Separator
    Accessible.focusable: activeFocusOnTab && enabled

    Keys.onPressed: event => {
        const toward = LayoutMirroring.enabled ? -keyStep : keyStep;
        switch (event.key) {
        case Qt.Key_Left:
            if (vertical)
                return;
            stepped(-toward);
            break;
        case Qt.Key_Right:
            if (vertical)
                return;
            stepped(toward);
            break;
        case Qt.Key_Up:
            if (!vertical)
                return;
            stepped(-keyStep);
            break;
        case Qt.Key_Down:
            if (!vertical)
                return;
            stepped(keyStep);
            break;
        case Qt.Key_Home:
            reset();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: root.stateColor
        opacity: {
            if (grip.pressed)
                return Style.stateLayerPressed;
            if (root.activeFocus)
                return Style.stateLayerFocus;
            return grip.containsMouse ? Style.stateLayerHover : 0;
        }

        Behavior on opacity {
            enabled: !Style.reduceMotion
            DAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.vertical ? parent.width : root.lineWidth
        height: root.vertical ? root.lineWidth : parent.height
        color: root.lineColor
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.vertical ? root.handleLength : Style.outlineWidthFocused
        height: root.vertical ? Style.outlineWidthFocused : root.handleLength
        radius: Style.cornerRadiusFull
        color: Style.primary
        opacity: root.engaged ? 1 : 0

        Behavior on opacity {
            enabled: !Style.reduceMotion
            DAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }
    }

    MouseArea {
        id: grip

        property real pressAt: 0
        property bool dragging: false

        function scenePosition(mouse) {
            const point = mapToItem(null, mouse.x, mouse.y);
            return root.vertical ? point.y : point.x;
        }

        function finish(canceled) {
            if (!dragging)
                return;
            dragging = false;
            if (canceled)
                root.canceled();
            root.finished();
        }

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.vertical ? Qt.SplitVCursor : Qt.SplitHCursor
        acceptedButtons: Qt.LeftButton
        onPressed: mouse => {
            pressAt = scenePosition(mouse);
            dragging = false;
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const offset = scenePosition(mouse) - pressAt;
            if (!dragging) {
                // Started first, so handlers can capture state before bindings on dragging update.
                root.started();
                dragging = true;
            }
            root.moved(!root.vertical && root.LayoutMirroring.enabled ? -offset : offset);
        }
        onReleased: finish(false)
        onCanceled: finish(true)
        onDoubleClicked: root.reset()
    }
}
