pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.DCommon.Common
import qs.DCommon.Widgets

Popup {
    id: root

    property Item anchorItem: parent
    property Item highlightedItem: null
    default property alias rows: column.children
    property Popup parentMenu: null
    property Popup submenu: null
    property Item submenuRow: null
    property Item pointedRow: null
    property bool coversParent: false
    property string backText: I18n.tr("Back", "menu row that returns to the parent menu")

    // for submenus: top level menu opens with large radius, submenu opens with smaller radius
    // when the submenu becomes active (by hovering / keyboard), it gets the large radius, parent gets the small one
    // the active one always has the large radius
    property Popup activeMenu: null
    readonly property Popup chainRoot: parentMenu ? parentMenu.chainRoot : root
    readonly property bool active: chainRoot.activeMenu === root
    readonly property bool motionEnabled: FileBrowserMetrics.animationsEnabled
    // opening and closing immediately sets the radius so there is no morph
    property bool snapShape: false
    property real containerRadius: active ? Style.cornerRadiusL : Style.cornerRadiusS

    Behavior on containerRadius {
        enabled: root.motionEnabled && !root.snapShape
        DAnim {
            duration: Style.expressiveDurations.expressiveFastSpatial
            easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
        }
    }

    function activate() {
        chainRoot.activeMenu = root;
    }

    function openAt(pointX, pointY) {
        x = pointX;
        y = pointY;
        open();
    }

    function openSubmenu(child, row) {
        const source = row ?? activeRow();
        const fromKeys = highlightedItem !== null && highlightedItem === source;
        closeSubmenu();
        submenu = child;
        submenuRow = source;
        highlight(source);
        child.openBeside(root, source);
        if (!fromKeys)
            return;
        child.activate();
        child.highlightEdge(false);
    }

    function closeSubmenu() {
        const child = submenu;
        submenu = null;
        submenuRow = null;
        if (child)
            child.close();
    }

    function openBeside(menu, row) {
        const host = parent;
        const frame = menu.background;
        const edge = frame.mapToItem(null, 0, 0);
        const after = edge.x + frame.width - FileBrowserMetrics.submenuOverlap;
        const before = edge.x + FileBrowserMetrics.submenuOverlap - width;
        const fitsAfter = after + width <= frame.Window.width;
        const fitsBefore = before >= 0;
        const preferAfter = I18n.isRtl ? !fitsBefore : fitsAfter || !fitsBefore;
        const top = row ? row.mapToItem(null, 0, 0).y - topPadding : edge.y;
        const point = host.mapFromItem(null, preferAfter ? after : before, top);
        parentMenu = menu;
        coversParent = !fitsAfter && !fitsBefore;
        openAt(point.x, point.y);
    }

    function leaveSubmenu() {
        closeSubmenu();
        flick.forceActiveFocus();
    }

    function back() {
        if (parentMenu)
            parentMenu.leaveSubmenu();
    }

    function activeRow() {
        if (highlightedItem && highlightedItem !== submenuRow)
            return highlightedItem;
        // the menu's pointer tracking runs first. Not using `pointedRow` causes inconsistencies
        return pointedRow ?? navigableItems().find(item => item.hovered) ?? highlightedItem;
    }

    function rowAt(sceneX, sceneY) {
        return navigableItems().find(item => item.contains(item.mapFromItem(null, sceneX, sceneY))) ?? null;
    }

    function aimsAtSubmenu(deltaX, deltaY) {
        if (!submenu)
            return false;
        const side = submenu.background.mapToItem(null, 0, 0).x > background.mapToItem(null, 0, 0).x ? 1 : -1;
        return deltaX * side > Math.abs(deltaY) * FileBrowserMetrics.submenuAimSlope;
    }

    function pointAt(row, aiming) {
        if (row === pointedRow)
            return;
        pointedRow = row;
        submenuIntent.stop();
        if (!row || row === submenuRow)
            return;
        if (submenu && !aiming) {
            followPointer();
            return;
        }
        submenuIntent.restart();
    }

    function followPointer() {
        const row = pointedRow;
        if (!row || row === submenuRow)
            return;
        if (row.submenu) {
            // not click() because that simulates a click and causes a ripple effect through that
            row.clicked();
            return;
        }
        if (!submenu)
            return;
        leaveSubmenu();
        highlight(null);
    }

    function navigableItems() {
        return visibleRows().filter(item => item.enabled);
    }

    function visibleRows() {
        const found = [];
        collectRows(column, found);
        return found;
    }

    function collectRows(item, out) {
        for (const child of item.children) {
            if (!child.visible)
                continue;
            if (child instanceof FileMenuItem) {
                out.push(child);
                continue;
            }
            collectRows(child, out);
        }
    }

    function highlight(item) {
        if (highlightedItem)
            highlightedItem.highlighted = false;
        highlightedItem = item;
        if (!item)
            return;
        item.highlighted = true;
        const top = item.mapToItem(column, 0, 0).y;
        const bottom = top + item.height;
        if (top < flick.contentY) {
            flick.contentY = top;
            return;
        }
        if (bottom > flick.contentY + flick.height)
            flick.contentY = bottom - flick.height;
    }

    function moveHighlight(step) {
        const items = navigableItems();
        if (items.length === 0)
            return;
        const current = items.indexOf(highlightedItem);
        if (current < 0) {
            highlight(step > 0 ? items[0] : items[items.length - 1]);
            return;
        }
        highlight(items[(current + step + items.length) % items.length]);
    }

    function highlightEdge(last) {
        const items = navigableItems();
        if (items.length === 0)
            return;
        highlight(last ? items[items.length - 1] : items[0]);
    }

    width: FileBrowserMetrics.menuWidth
    padding: Style.spacingXS
    margins: 0
    modal: parentMenu === null
    dim: modal
    focus: true
    closePolicy: parentMenu ? Popup.NoAutoClose : Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Item {
        HoverHandler {
            blocking: true
        }
    }
    onAboutToShow: {
        highlight(null);
        pointedRow = null;
        flick.contentY = 0;
        if (parentMenu)
            return;
        snapShape = true;
        activate();
        snapShape = false;
    }
    onAboutToHide: {
        closeSubmenu();
        if (!parentMenu)
            return;
        if (parentMenu.submenu !== root) {
            // The parent stays open and takes the large shape back.
            if (active)
                parentMenu.activate();
            return;
        }
        parentMenu.submenu = null;
        parentMenu.submenuRow = null;
        parentMenu.close();
    }
    onClosed: {
        snapShape = true;
        parentMenu = null;
        coversParent = false;
        activeMenu = null;
        snapShape = false;
    }

    background: Item {
        ElevationShadow {
            anchors.fill: parent
            level: Style.elevationLevel2
            fallbackOffset: Style.spacingXS
            targetRadius: root.containerRadius
            targetColor: Style.cardSurface
            borderColor: Style.outlineMedium
            borderWidth: Style.layerOutlineWidth
            shadowEnabled: Style.elevationEnabled && Style.popoutElevationEnabled
        }
    }

    contentItem: DFlickable {
        id: flick

        implicitHeight: Math.min(column.height, Math.max(Style.menuItemHeight * 3, flick.Window.height - FileBrowserMetrics.menuMargin * 2))
        contentWidth: width
        contentHeight: column.height
        clip: true
        focus: true

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Down:
            case Qt.Key_J:
                root.moveHighlight(1);
                break;
            case Qt.Key_Up:
            case Qt.Key_K:
                root.moveHighlight(-1);
                break;
            case Qt.Key_Left:
            case Qt.Key_Backspace:
            case Qt.Key_Escape:
                if (!root.parentMenu)
                    return;
                root.back();
                break;
            case Qt.Key_Right:
                if (!root.highlightedItem?.submenu)
                    return;
                root.highlightedItem.click();
                break;
            case Qt.Key_Home:
                root.highlightEdge(false);
                break;
            case Qt.Key_End:
                root.highlightEdge(true);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (!root.highlightedItem)
                    return;
                root.highlightedItem.click();
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        HoverHandler {
            id: pointer

            property point restingSpot

            // Reach over the padding so the whole menu counts as hovered.
            margin: root.padding

            // A resting pointer keeps reporting point changes.
            onPointChanged: {
                const spot = point.scenePosition;
                const deltaX = spot.x - restingSpot.x;
                const deltaY = spot.y - restingSpot.y;
                if (deltaX === 0 && deltaY === 0)
                    return;
                restingSpot = spot;
                root.activate();
                if (root.highlightedItem && root.highlightedItem !== root.submenuRow)
                    root.highlight(null);
                root.pointAt(root.rowAt(spot.x, spot.y), root.aimsAtSubmenu(deltaX, deltaY));
            }
            onHoveredChanged: {
                if (!hovered)
                    root.pointedRow = null;
            }
        }

        Timer {
            id: submenuIntent

            interval: FileBrowserMetrics.submenuDelay
            onTriggered: root.followPointer()
        }

        Column {
            id: column

            property Item firstRow: null
            property Item lastRow: null
            readonly property real edgeRadius: Math.max(0, root.containerRadius - root.padding)

            function scheduleEdges() {
                Qt.callLater(updateEdges);
            }

            function updateEdges() {
                if (!root.visible)
                    return;
                const rows = root.visibleRows();
                firstRow = rows[0] ?? null;
                lastRow = rows[rows.length - 1] ?? null;
            }

            width: parent.width
            spacing: 0

            onChildrenChanged: scheduleEdges()
            onVisibleChanged: {
                if (visible)
                    updateEdges();
            }

            FileMenuItem {
                visible: root.coversParent
                iconName: "arrow_back"
                text: root.backText
                onClicked: root.back()
            }

            FileMenuDivider {
                visible: root.coversParent
            }
        }
    }

    enter: Transition {
        enabled: root.motionEnabled

        DAnim {
            property: "opacity"
            from: 0
            to: 1
            duration: Style.expressiveDurations.expressiveEffects
            easing.bezierCurve: Style.expressiveCurves.expressiveEffects
        }
    }

    exit: Transition {
        enabled: root.motionEnabled

        DAnim {
            property: "opacity"
            from: 1
            to: 0
            duration: Style.expressiveDurations.expressiveFastEffects
            easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
        }
    }
}
