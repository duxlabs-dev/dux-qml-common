pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// Declare after FloatingWindowControls so the grip wins over the top resize edge.
Item {
    id: root

    required property var controls
    property bool doubleClickMaximizes: true
    // Off when the app opens its own menu from menuRequested.
    property bool defaultMenu: true
    readonly property bool hot: area.containsMouse || area.pressed || area.moving
    readonly property bool motion: !Style.reduceMotion && !Style.motionOff
    readonly property bool maximized: controls?.targetWindow?.maximized ?? false

    signal menuRequested(point at)
    signal closeRequested

    function openMenu(at, centered) {
        menuRequested(at);
        if (!defaultMenu)
            return;
        menuLoader.active = true;
        const menu = menuLoader.item as DMenu;
        const leading = I18n.isRtl ? at.x - menu.width : at.x;
        menu.openAt(centered ? at.x - menu.width / 2 : leading, at.y);
    }

    function openMenuBelowPill() {
        openMenu(Qt.point(width / 2, pill.y + pill.height + Style.spacingXS), true);
    }

    implicitWidth: Style.spacingXL * 6
    implicitHeight: Style.windowInset + Style.spacingXS
    activeFocusOnTab: true
    Accessible.role: Accessible.Grip
    Accessible.name: I18n.tr("Window handle", "accessible name of the bar that moves the window and opens its menu")
    Accessible.focusable: true
    Accessible.onPressAction: openMenuBelowPill()

    Keys.onPressed: event => {
        const mods = event.modifiers & ~Qt.KeypadModifier;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Menu:
            if (mods !== Qt.NoModifier)
                return;
            break;
        case Qt.Key_F10:
            if (mods !== Qt.ShiftModifier)
                return;
            break;
        default:
            return;
        }
        openMenuBelowPill();
        event.accepted = true;
    }

    Rectangle {
        id: pill

        anchors.centerIn: parent
        width: root.hot ? Style.bottomSheetHandleWidth * 1.5 : Style.bottomSheetHandleWidth
        height: Style.bottomSheetHandleHeight
        radius: Style.fullRadius(width, height)
        color: root.hot ? Style.onSurfaceVariant : Style.onSurfaceVariant_40

        FocusRing {
            visible: root.activeFocus
        }

        Behavior on width {
            enabled: root.motion

            DAnim {
                duration: Style.expressiveDurations.expressiveFastSpatial
                easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
            }
        }

        Behavior on color {
            enabled: root.motion

            DColorAnim {
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }
    }

    readonly property var _backingWindow: root.Window.window

    HoverHandler {
        parent: root._backingWindow?.contentItem ?? null
        enabled: area.moving && !!root._backingWindow?.contentItem
        onHoveredChanged: {
            if (!hovered)
                area.leftSurface = true;
            else if (area.leftSurface)
                area.clearMoving();
        }
    }

    Connections {
        target: root._backingWindow
        function onActiveChanged() {
            if (!root._backingWindow?.active && area.moving)
                area.clearMoving();
        }
    }

    MouseArea {
        id: area

        property point origin
        // A system move takes the pointer, so start it on the first drag, leaving the press free for a hold.
        property bool moving: false
        property bool leftSurface: false

        function clearMoving() {
            moving = false;
            leftSurface = false;
        }

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: pressed || moving ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: mouse => {
            origin = Qt.point(mouse.x, mouse.y);
            clearMoving();
        }
        onPositionChanged: mouse => {
            if (moving || !(pressedButtons & Qt.LeftButton))
                return;
            if (Math.abs(mouse.x - origin.x) < Qt.styleHints.startDragDistance && Math.abs(mouse.y - origin.y) < Qt.styleHints.startDragDistance)
                return;
            moving = true;
            leftSurface = false;
            root.controls.tryStartMove();
        }
        onReleased: clearMoving()
        onContainsMouseChanged: {
            if (containsMouse && moving)
                clearMoving();
        }
        onPressAndHold: mouse => {
            if (moving || mouse.button !== Qt.LeftButton)
                return;
            root.openMenu(Qt.point(root.width / 2, root.height), true);
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.openMenu(Qt.point(mouse.x, mouse.y), false);
        }
        onDoubleClicked: mouse => {
            if (mouse.button !== Qt.LeftButton || !root.doubleClickMaximizes)
                return;
            root.controls.tryToggleMaximize();
        }
    }

    // Built on first use, so an app with its own menu never creates one.
    Loader {
        id: menuLoader

        active: false

        sourceComponent: DMenu {
            id: windowMenu

            parent: root

            DMenuItem {
                visible: root.controls?.canMaximize ?? false
                iconName: root.maximized ? "fullscreen_exit" : "fullscreen"
                text: root.maximized ? I18n.tr("Restore", "window handle menu item") : I18n.tr("Maximize", "window handle menu item")
                onClicked: {
                    windowMenu.close();
                    root.controls.tryToggleMaximize();
                }
            }

            DMenuItem {
                iconName: "close"
                text: I18n.tr("Close", "window handle menu item that closes the window")
                onClicked: {
                    windowMenu.close();
                    root.closeRequested();
                }
            }
        }
    }
}
