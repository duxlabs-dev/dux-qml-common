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
    // in segmented style, every section becomes its own card with. `DMenuDivider`s are spacing instead of a visible line
    property bool segmented: false

    // for submenus: top level menu opens with large radius, submenu opens with smaller radius
    // when the submenu becomes active (by hovering / keyboard), it gets the large radius, parent gets the small one
    // the active one always has the large radius
    property Popup activeMenu: null
    readonly property Popup chainRoot: parentMenu ? parentMenu.chainRoot : root
    readonly property bool active: chainRoot.activeMenu === root
    readonly property bool motionEnabled: !Style.reduceMotion
    // opening and closing immediately sets the radius so there is no morph
    property bool snapShape: false
    // share of the card shown while opening. Rows never move, so a click always hits what it shows
    property real reveal: 1
    // y the menu was asked to open at; the card ends up higher when the window edge pushes it up
    property real anchorY: NaN
    property real containerRadius: active ? Style.cornerRadiusL : Style.cornerRadiusS

    Behavior on containerRadius {
        enabled: root.motionEnabled && !root.snapShape
        DAnim {
            duration: Style.expressiveDurations.expressiveFastSpatial
            easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
        }
    }

    component Surface: ElevationShadow {
        level: Style.elevationLevel2
        fallbackOffset: Style.spacingXS
        targetColor: Style.cardSurface
        borderColor: Style.outlineMedium
        borderWidth: Style.layerOutlineWidth
        shadowEnabled: Style.elevationEnabled && Style.popoutElevationEnabled
    }

    function activate() {
        chainRoot.activeMenu = root;
    }

    function openAt(pointX, pointY) {
        x = pointX;
        y = pointY;
        anchorY = pointY;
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
        const top = row ? row.mapToItem(null, 0, 0).y - topPadding : menu.background.mapToItem(null, 0, 0).y;
        parentMenu = menu;
        // y of a closed popup still reads where it was last shown, so it can't be read back
        const target = parent.mapFromItem(null, 0, top).y;
        y = target;
        anchorY = target;
        placeBesideParent();
        open();
    }

    function placeBesideParent() {
        if (!parentMenu)
            return;
        const frame = parentMenu.background;
        const edge = frame.mapToItem(null, 0, 0).x;
        const after = edge + frame.width - Style.submenuOverlap;
        const before = edge + Style.submenuOverlap - width;
        const fitsAfter = after + width <= frame.Window.width;
        const fitsBefore = before >= 0;
        const preferAfter = I18n.isRtl ? !fitsBefore : fitsAfter || !fitsBefore;
        coversParent = !fitsAfter && !fitsBefore;
        x = parent.mapFromItem(null, preferAfter ? after : before, 0).x;
    }

    // the point or anchor item it opens from is closer to its lower edge
    function opensUpwards() {
        if (!parent || !anchorItem)
            return false;
        const middle = background.mapToItem(null, 0, height / 2).y;
        if (middle < parent.mapToItem(null, 0, anchorY).y)
            return true;
        // a submenu shares its parent's anchor item but opens beside a row
        return !parentMenu && middle < anchorItem.mapToItem(null, 0, 0).y;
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
        return deltaX * side > Math.abs(deltaY) * Style.submenuAimSlope;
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
        return column.visibleRows();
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

    // A clicked row keeps the focus and would take Enter from the highlighted one.
    function highlightByKey(item) {
        flick.forceActiveFocus();
        highlight(item);
    }

    function moveHighlight(step) {
        const items = navigableItems();
        if (items.length === 0)
            return;
        const current = items.indexOf(highlightedItem);
        if (current < 0) {
            highlightByKey(step > 0 ? items[0] : items[items.length - 1]);
            return;
        }
        highlightByKey(items[(current + step + items.length) % items.length]);
    }

    function highlightEdge(last) {
        const items = navigableItems();
        if (items.length === 0)
            return;
        highlightByKey(last ? items[items.length - 1] : items[0]);
    }

    width: Math.max(Style.menuWidth, Math.min(column.rowsWidth + leftPadding + rightPadding, flick.Window.width - Style.menuScreenMargin * 2))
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
    onWidthChanged: placeBesideParent()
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
        reveal = 1;
        anchorY = NaN;
        snapShape = false;
    }

    background: Item {
        id: backdrop

        // the card grows from the edge it is anchored to, never shorter than its rounded corners
        readonly property bool upwards: root.reveal < 1 && root.opensUpwards()
        readonly property real shownHeight: Math.max(Math.min(height, Style.cornerRadiusL * 2), height * root.reveal)
        readonly property real shownY: upwards ? height - shownHeight : 0

        Surface {
            y: backdrop.shownY
            width: backdrop.width
            height: backdrop.shownHeight
            visible: !root.segmented
            targetRadius: root.containerRadius
        }

        // background cards for each section in segmented style
        Repeater {
            model: root.segmented ? column.sections.length : 0

            Surface {
                id: card

                required property int index
                readonly property var section: column.sections[index] ?? {
                    "top": 0,
                    "bottom": 0
                }
                readonly property real start: root.topPadding + section.top - flick.contentY - column.inset
                readonly property real end: root.topPadding + section.bottom - flick.contentY + column.inset
                // when one edge is outside the container (scrollable menus), that edge gets the menu's radius
                readonly property bool cutTop: start < backdrop.shownY
                readonly property bool cutBottom: end > backdrop.shownY + backdrop.shownHeight
                readonly property real topRadius: index === 0 || cutTop ? root.containerRadius : Style.cornerRadiusS
                readonly property real bottomRadius: index === column.sections.length - 1 || cutBottom ? root.containerRadius : Style.cornerRadiusS

                y: Math.max(backdrop.shownY, card.start)
                width: backdrop.width
                height: Math.min(backdrop.shownY + backdrop.shownHeight, card.end) - card.y
                visible: card.height > 0
                topLeftRadius: card.topRadius
                topRightRadius: card.topRadius
                bottomLeftRadius: card.bottomRadius
                bottomRightRadius: card.bottomRadius
            }
        }
    }

    contentItem: Item {
        implicitHeight: Math.min(column.height, Math.max(Style.menuItemHeight * 3, flick.Window.height - Style.menuScreenMargin * 2))

        Item {
            id: rowWindow

            y: Math.max(0, backdrop.shownY - root.topPadding)
            width: parent.width
            height: Math.max(0, Math.min(parent.height, backdrop.shownY + backdrop.shownHeight - root.topPadding) - y)
            clip: root.reveal < 1

            DFlickable {
                id: flick

                y: -rowWindow.y
                width: rowWindow.parent.width
                height: rowWindow.parent.height
                contentWidth: width
                contentHeight: column.height
                clip: true
                focus: true

                Keys.onPressed: event => {
                    const forwardKey = I18n.isRtl ? Qt.Key_Left : Qt.Key_Right;
                    const backwardKey = I18n.isRtl ? Qt.Key_Right : Qt.Key_Left;
                    switch (event.key) {
                    case Qt.Key_Down:
                    case Qt.Key_J:
                        root.moveHighlight(1);
                        break;
                    case Qt.Key_Up:
                    case Qt.Key_K:
                        root.moveHighlight(-1);
                        break;
                    case backwardKey:
                    case Qt.Key_Backspace:
                    case Qt.Key_Escape:
                        if (!root.parentMenu)
                            return;
                        root.back();
                        break;
                    case forwardKey:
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

                    interval: Style.submenuDelay
                    onTriggered: root.followPointer()
                }

                DMenuRows {
                    id: column

                    width: parent.width
                    segmented: root.segmented
                    inset: root.padding
                    // A row's radius is its surface's radius minus the inset, so the gap stays even around the curve
                    outerRadius: Math.max(0, root.containerRadius - inset)
                    sectionRadius: segmented ? Math.max(0, Style.cornerRadiusS - inset) : innerRadius
                    innerRadius: segmented ? sectionRadius : Math.min(Style.cornerRadiusS, outerRadius)

                    DMenuItem {
                        visible: root.coversParent
                        iconName: I18n.isRtl ? "arrow_forward" : "arrow_back"
                        text: root.backText
                        onClicked: root.back()
                    }

                    DMenuDivider {
                        visible: root.coversParent
                    }
                }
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

        DAnim {
            target: root
            property: "reveal"
            from: Style.menuGrow ? 0 : 1
            to: 1
            duration: Style.menuGrow ? Style.expressiveDurations.normal ?? Style.expressiveDurations.expressiveDefaultSpatial : 0
            easing.bezierCurve: Style.emphasizedDecel
        }
    }

    exit: Transition {
        enabled: root.motionEnabled

        DAnim {
            property: "opacity"
            from: 1
            to: 0
            duration: Style.menuGrow ? Style.expressiveDurations.expressiveEffects : Style.expressiveDurations.expressiveFastEffects
            easing.bezierCurve: Style.menuGrow ? Style.emphasizedAccel : Style.expressiveCurves.expressiveFastEffects
        }
    }
}
