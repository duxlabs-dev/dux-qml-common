import QtQuick
import qs.DCommon.Common

DActionButton {
    id: root

    required property Item coordinateItem
    property string label: ""
    property bool upDownKeysMove: true
    property bool dragging: false
    property bool canMoveUp: true
    property bool canMoveDown: true
    property bool dragCanceledPending: false

    signal started(point position)
    signal moved(point position)
    signal finished
    signal dragCanceled
    signal moveRequested(int delta)

    iconName: "drag_indicator"
    buttonSize: Style.iconButtonSize
    cursorShape: (dragging || (dragArea.pressed && !dragCanceledPending)) ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    tooltipText: (dragging || (dragArea.pressed && !dragCanceledPending)) ? null : I18n.tr("Drag to reorder")
    down: dragging || (dragArea.pressed && !dragCanceledPending)
    Accessible.name: label
    Accessible.description: I18n.tr("Drag to reorder")
    Accessible.onIncreaseAction: {
        if (root.enabled && root.canMoveDown)
            root.moveRequested(1);
    }
    Accessible.onDecreaseAction: {
        if (root.enabled && root.canMoveUp)
            root.moveRequested(-1);
    }

    Keys.onPressed: event => {
        if (!upDownKeysMove && (event.key === Qt.Key_Up || event.key === Qt.Key_Down))
            return;
        switch (event.key) {
        case Qt.Key_Up:
            if (root.canMoveUp)
                root.moveRequested(-1);
            event.accepted = true;
            return;
        case Qt.Key_Down:
            if (root.canMoveDown)
                root.moveRequested(1);
            event.accepted = true;
            return;
        case Qt.Key_Escape:
            if (!root.dragging)
                return;
            dragArea.dragStarted = false;
            root.dragCanceledPending = true;
            root.dragCanceled();
            event.accepted = true;
            return;
        }
    }

    MouseArea {
        id: cursorOverlay

        parent: ((dragArea.pressed && !root.dragCanceledPending) || root.dragging) ? (root.Window.contentItem ?? root) : root
        anchors.fill: parent
        z: 999999
        visible: (dragArea.pressed && !root.dragCanceledPending) || root.dragging
        enabled: visible
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        cursorShape: Qt.ClosedHandCursor
    }

    MouseArea {
        id: dragArea

        property point dragOrigin: Qt.point(0, 0)
        property bool dragStarted: false

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: false
        preventStealing: true

        onPressed: mouse => {
            root.dragCanceledPending = false;
            root.forceActiveFocus(Qt.MouseFocusReason);
            dragOrigin = root.coordinateItem.mapFromItem(dragArea, mouse.x, mouse.y);
            dragStarted = false;
        }
        onPositionChanged: mouse => {
            if (!pressed || root.dragCanceledPending)
                return;
            const pos = root.coordinateItem.mapFromItem(dragArea, mouse.x, mouse.y);
            if (!dragStarted) {
                if (Math.hypot(pos.x - dragOrigin.x, pos.y - dragOrigin.y) < Qt.styleHints.startDragDistance)
                    return;
                dragStarted = true;
                root.started(dragOrigin);
            }
            if (root.dragging)
                root.moved(pos);
        }
        onReleased: {
            if (dragStarted && root.dragging)
                root.finished();
            dragStarted = false;
            root.dragCanceledPending = false;
        }
        onCanceled: {
            if (dragStarted)
                root.dragCanceled();
            dragStarted = false;
            root.dragCanceledPending = false;
        }
    }
}
