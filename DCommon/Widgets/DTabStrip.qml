pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.DCommon.Common

// Not a DReorderList, which only lays out vertically.
Item {
    id: row

    property var model
    property int currentIndex: -1
    property bool connected: true
    property bool addButtonVisible: true
    property string addTooltip: ""
    property real tabMinWidth: Style.tabMinWidth * 2
    property real tabMaxWidth: Style.fieldDefaultWidth
    property real floatingTabHeight: Style.buttonHeightXS
    property bool dropEnabled: false
    property int dropHoverDelay: 700
    // (index, model roles) => {title, tooltip, icon, marked, closable}; bindings follow whatever it reads.
    // Without closable, every tab but the only one has a close button.
    property var tabInfo: (index, model) => model

    property int draggingIndex: -1
    property var order: []
    property var positions: []
    property var widths: []
    property real dragX: 0
    property real pressOffset: 0
    property bool populated: false
    property bool snapScroll: false
    property real entrySum: 0
    property real closingCount: 0
    property int dropIndex: -1
    readonly property real tabSpacing: connected ? Style.spacingS : Style.spacingXS
    readonly property real tabHeight: connected ? Style.windowChromeHeight - Style.windowChromeInset : floatingTabHeight
    // Connected tabs keep their content on the window buttons' line; the rest of the tab joins the toolbar.
    readonly property real contentHeight: connected ? Style.windowButtonSize : tabHeight
    readonly property real contentCenter: height - tabHeight + contentHeight / 2
    readonly property real tabRadius: Style.cornerRadiusM
    readonly property real filletSize: connected ? Math.min(tabRadius, tabHeight / 2) : 0
    readonly property real focusHeadroom: Style.spacingXS
    // Runs the joined tab's antialiased bottom edge past the clip so it meets the toolbar on a whole pixel.
    readonly property real seamBleed: connected ? Style.spacingXS : 0
    readonly property real buttonMargin: Style.spacingXS + Style.spacingXXS - filletSize
    // Whole pixels: a fractional width would sawtooth the strapline against stripRoom.
    readonly property real stripRoom: Math.max(0, Math.floor(width - (addButtonVisible ? addButton.width + buttonMargin : 0)))
    readonly property bool motion: !Style.reduceMotion && !Style.motionOff
    // Where an eased contentX write is heading; layout() redirects if that overshoots nextMax.
    property real scrollTarget: 0
    // Fractional width keeps the right edge steady on resize; layout() snaps tabs to whole pixels.
    readonly property real effectiveCount: Math.max(1, entrySum, closingCount)
    readonly property real tabWidth: Math.max(tabMinWidth, Math.min(tabMaxWidth, (stripRoom - filletSize * 2 - (effectiveCount - 1) * tabSpacing) / effectiveCount))

    signal activated(int index)
    signal tabDoubleClicked(int index)
    signal closeRequested(int index)
    signal moveRequested(int from, int to)
    signal addRequested
    // at is in item's coordinates.
    signal contextMenuRequested(int index, Item item, point at)
    signal dropHovered(int index)
    signal dropped(int index, var drop)

    NumberAnimation {
        id: closeAnim

        target: row
        property: "closingCount"
        duration: Style.expressiveDurations.expressiveEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Style.expressiveCurves.expressiveEffects
        onFinished: row.closingCount = 0
    }

    Timer {
        id: populateTimer

        interval: 0
        onTriggered: row.populated = true
    }

    Timer {
        id: dropHoverTimer

        interval: row.dropHoverDelay
        onTriggered: {
            if (row.dropIndex < 0 || row.dropIndex >= tabRepeater.count)
                return;
            row.dropHovered(row.dropIndex);
        }
    }

    implicitHeight: Math.max(addButton.height, tabHeight)
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true
    onVisibleChanged: {
        if (!visible)
            endDrop();
    }

    function identityOrder() {
        return Array.from({
            "length": tabRepeater.count
        }, (_, index) => index);
    }

    function syncEntrySum() {
        let sum = 0;
        for (let i = 0; i < tabRepeater.count; i++) {
            const item = tabRepeater.itemAt(i);
            sum += item ? (item.entry ?? 1) : 1;
        }
        entrySum = sum;
    }

    // Behavior off: cancels a reveal that aimed past max while strip.width was still 0.
    function snapContentX(value) {
        scrollTarget = value;
        snapScroll = true;
        strip.contentX = value;
        snapScroll = false;
    }

    function layout() {
        let cursor = filletSize;
        let placed = false;
        const nextPos = [];
        const nextWidth = [];
        for (const index of draggingIndex >= 0 ? order : identityOrder()) {
            const item = tabRepeater.itemAt(index);
            if (!item)
                continue;
            const entry = item.entry ?? 1;
            if (placed)
                cursor += tabSpacing * entry;
            const left = Math.round(cursor);
            cursor += tabWidth * entry;
            const right = Math.round(cursor);
            nextPos[index] = left;
            nextWidth[index] = Math.max(0, right - left);
            placed = true;
        }
        positions = nextPos;
        widths = nextWidth;
        const prevMax = Math.max(0, strapline.width - strip.width);
        // A strip that still fits is already at the scroll limit.
        const pinnedRight = !LayoutMirroring.enabled && strip.contentX >= prevMax - 1;
        strapline.width = placed ? Math.max(0, Math.round(cursor + filletSize)) : 0;
        const nextMax = Math.max(0, strapline.width - strip.width);
        if (pinnedRight && nextMax > prevMax && currentIndex === tabRepeater.count - 1) {
            snapContentX(nextMax);
            return;
        }
        // Content fits: snap so a mid-flight Behavior (contentX still 0) cannot keep going.
        if (nextMax === 0) {
            snapContentX(0);
            return;
        }
        if (Math.max(strip.contentX, scrollTarget) > nextMax) {
            scrollTarget = nextMax;
            strip.contentX = nextMax;
        }
    }

    function reset() {
        endDrop();
        draggingIndex = -1;
        order = identityOrder();
        layout();
        Qt.callLater(row.revealCurrent);
    }

    function physicalX(logical, width) {
        return row.LayoutMirroring.enabled ? strapline.width - logical - width : logical;
    }

    function logicalX(physical) {
        return row.LayoutMirroring.enabled ? strapline.width - physical : physical;
    }

    function begin(index, pointerX) {
        if (!tabRepeater.itemAt(index) || tabRepeater.count < 2)
            return;
        order = identityOrder();
        draggingIndex = index;
        pressOffset = pointerX - (positions[index] ?? filletSize);
        dragX = positions[index] ?? filletSize;
        if (index !== currentIndex)
            activated(index);
    }

    function dragTo(pointerX) {
        const item = tabRepeater.itemAt(draggingIndex);
        if (!item)
            return;
        dragX = Math.max(filletSize, Math.min(strapline.width - filletSize - item.width, pointerX - pressOffset));
        const from = order.indexOf(draggingIndex);
        let target = from;
        for (let slot = 0; slot < order.length; slot++) {
            const other = tabRepeater.itemAt(order[slot]);
            if (slot === from || !other)
                continue;
            const middle = positions[order[slot]] + other.width / 2;
            if (slot < from && dragX < middle)
                target = Math.min(target, slot);
            if (slot > from && dragX + item.width > middle)
                target = Math.max(target, slot);
        }
        if (target === from)
            return;
        const next = order.slice();
        next.splice(from, 1);
        next.splice(target, 0, draggingIndex);
        order = next;
        layout();
    }

    function finish() {
        const from = draggingIndex;
        if (from < 0)
            return;
        const to = order.indexOf(from);
        draggingIndex = -1;
        if (to !== from)
            moveRequested(from, to);
        reset();
    }

    function reveal(index) {
        if (strip.width <= 0)
            return;
        const item = tabRepeater.itemAt(index);
        if (!item)
            return;
        const inset = filletSize + strip.fadeInset;
        const leftEdge = Math.max(0, item.x - inset);
        const rightEdge = Math.min(strapline.width, item.x + item.width + inset);
        if (leftEdge < strip.contentX) {
            scrollTarget = leftEdge;
            strip.contentX = leftEdge;
            return;
        }
        if (rightEdge > strip.contentX + strip.width) {
            scrollTarget = rightEdge - strip.width;
            strip.contentX = scrollTarget;
        }
    }

    onCurrentIndexChanged: reveal(currentIndex)
    onConnectedChanged: layout()
    onFilletSizeChanged: layout()
    onStripRoomChanged: layout()
    // Opening or shrinking tabs can push the current tab out of view; reveal after positions update.
    onTabWidthChanged: {
        layout();
        if (draggingIndex < 0)
            Qt.callLater(row.revealCurrent);
    }

    function revealCurrent() {
        reveal(currentIndex);
    }

    function tabAt(physicalX) {
        if (physicalX < strip.contentX || physicalX >= strip.contentX + strip.width)
            return -1;
        for (let i = 0; i < tabRepeater.count; i++) {
            const item = tabRepeater.itemAt(i);
            if (item && physicalX >= item.x && physicalX < item.x + item.width)
                return i;
        }
        return -1;
    }

    function trackDrop(physicalX) {
        const index = tabAt(physicalX);
        if (index === dropIndex)
            return;
        dropIndex = index;
        dropHoverTimer.stop();
        if (index >= 0 && index !== currentIndex)
            dropHoverTimer.start();
    }

    function endDrop() {
        dropHoverTimer.stop();
        dropIndex = -1;
    }

    // Positions are kept by index, so reset after the repeater has moved its items.
    Connections {
        target: row.model?.rowsMoved ? row.model : null

        function onRowsMoved() {
            if (row.draggingIndex < 0)
                Qt.callLater(row.reset);
        }
    }

    DFlickable {
        id: strip

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: -row.focusHeadroom
        anchors.bottom: parent.bottom
        width: Math.min(row.stripRoom, strapline.width)
        wheelEnabled: false
        interactive: false
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        contentWidth: strapline.width
        contentHeight: height
        // Narrow strips fade less, so the current tab fits between the fades.
        fadeLength: Math.max(0, Math.min(Style.spacingXL, Math.floor((width - row.tabMinWidth) / 2 - row.filletSize)))
        layer.enabled: contentWidth > width && fadeInset > 0 && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: DSideFade {
            view: strip
            pixelAligned: true
        }
        onWidthChanged: {
            const max = Math.max(0, contentWidth - width);
            if (max === 0 || contentX > max)
                row.snapContentX(max);
            // fadeLength follows the new width only after this handler.
            Qt.callLater(row.revealCurrent);
        }

        Behavior on contentX {
            enabled: row.motion && row.draggingIndex < 0 && !row.snapScroll

            DAnim {
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }

        function scrollBy(delta) {
            row.scrollTarget = Math.max(0, Math.min(Math.max(0, contentWidth - width), contentX - delta));
            contentX = row.scrollTarget;
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.angleDelta.y !== 0)
                    strip.scrollBy(event.angleDelta.y);
            }
        }

        // A vertical WheelHandler never sees pure sideways input: thumb and tilt wheels, touchpad swipes.
        WheelHandler {
            orientation: Qt.Horizontal
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.angleDelta.y === 0)
                    strip.scrollBy(event.angleDelta.x);
            }
        }

        Item {
            id: strapline

            height: strip.height

            Loader {
                anchors.fill: parent
                active: row.dropEnabled
                onActiveChanged: row.endDrop()

                sourceComponent: DropArea {
                    onEntered: drag => row.trackDrop(drag.x)
                    onPositionChanged: drag => row.trackDrop(drag.x)
                    onExited: row.endDrop()
                    onDropped: drop => {
                        const index = row.tabAt(drop.x);
                        row.endDrop();
                        if (index >= 0)
                            row.dropped(index, drop);
                    }
                }
            }

            Repeater {
                id: tabRepeater

                model: row.model
                onCountChanged: {
                    if (count === 0) {
                        populateTimer.stop();
                        closeAnim.stop();
                        row.populated = false;
                        row.entrySum = 0;
                        row.closingCount = 0;
                        return;
                    }
                    if (!row.populated)
                        populateTimer.restart();
                }
                onItemRemoved: {
                    // Indexes after the removed tab shift, so a pending hover would land on a neighbor.
                    row.endDrop();
                    const prev = row.effectiveCount;
                    row.syncEntrySum();
                    if (row.motion && row.populated && prev > row.entrySum) {
                        closeAnim.stop();
                        closeAnim.from = prev;
                        closeAnim.to = row.entrySum;
                        row.closingCount = prev;
                        closeAnim.start();
                    } else {
                        closeAnim.stop();
                        row.closingCount = 0;
                    }
                    row.reset();
                }

                StyledButton {
                    id: tab

                    required property int index
                    required property var model
                    readonly property var info: row.tabInfo(index, model) ?? ({})
                    readonly property string title: info.title ?? ""
                    readonly property string tooltip: info.tooltip ?? ""
                    readonly property string iconName: info.icon ?? ""
                    readonly property bool marked: info.marked ?? false
                    readonly property bool current: index === row.currentIndex
                    readonly property bool joined: row.connected && current
                    readonly property bool dragging: row.draggingIndex === index
                    readonly property bool closable: info.closable ?? tabRepeater.count > 1
                    readonly property bool dropTarget: row.dropIndex === index
                    property real entry: 1
                    property bool ready: false
                    readonly property real pillRadius: Style.pillControls ? Style.fullRadius(width, height) : Style.cornerRadiusL
                    readonly property color contentColor: {
                        if (dropTarget)
                            return Style.onPrimaryContainer;
                        if (row.connected)
                            return current ? Style.onSurface : Style.onSurfaceVariant;
                        return current ? Style.onSelectedContainer : Style.onSurfaceVariant;
                    }

                    function requestMenu(at) {
                        row.contextMenuRequested(index, tab, at);
                    }

                    x: row.physicalX(dragging ? row.dragX : (row.positions[index] ?? row.filletSize), width)
                    z: dragging ? 2 : current ? 1 : 0
                    focusPolicy: Qt.TabFocus
                    implicitWidth: row.widths[index] ?? Math.round(row.tabWidth * entry)
                    y: row.connected ? strapline.height - height : row.focusHeadroom + (row.height - height) / 2
                    implicitHeight: row.tabHeight
                    topLeftRadius: row.connected ? row.tabRadius : pillRadius
                    topRightRadius: row.connected ? row.tabRadius : pillRadius
                    bottomLeftRadius: row.connected ? 0 : pillRadius
                    bottomRightRadius: row.connected ? 0 : pillRadius
                    bottomInset: -row.seamBleed
                    color: {
                        if (dropTarget)
                            return Style.primaryContainer;
                        if (row.connected)
                            return current || dragging ? Style.foregroundColor(Style.cardSurface, true) : "transparent";
                        return current ? Style.selectedColor(true) : Style.foregroundColor(Style.hostChipSurface, true);
                    }
                    Accessible.role: Accessible.PageTab
                    Accessible.name: tab.title
                    Accessible.selected: current
                    onEntryChanged: {
                        if (!ready)
                            return;
                        row.syncEntrySum();
                        row.layout();
                    }
                    Component.onCompleted: {
                        if (row.motion && row.populated) {
                            entry = 0;
                            entryAnim.start();
                        }
                        ready = true;
                        row.syncEntrySum();
                        row.reset();
                    }
                    onClicked: row.activated(index)
                    onDoubleClicked: row.tabDoubleClicked(index)
                    Keys.onPressed: event => {
                        const shifted = (event.modifiers & Qt.ShiftModifier) !== 0;
                        if (event.key !== Qt.Key_Menu && !(event.key === Qt.Key_F10 && shifted))
                            return;
                        event.accepted = true;
                        requestMenu(Qt.point(width / 2, height / 2));
                    }

                    NumberAnimation {
                        id: entryAnim

                        target: tab
                        property: "entry"
                        from: 0
                        to: 1
                        duration: Style.expressiveDurations.expressiveEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                        onFinished: {
                            if (tab.current)
                                row.revealCurrent();
                        }
                    }

                    // Concave flares that join the active tab into the toolbar row below.
                    Shape {
                        LayoutMirroring.enabled: false
                        x: -row.filletSize
                        y: tab.height - row.filletSize
                        width: row.filletSize
                        height: row.filletSize + row.seamBleed
                        opacity: Math.min(1, tab.entry * 2)
                        visible: tab.joined && row.filletSize > 0
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: 0
                            fillColor: tab.color
                            startX: row.filletSize
                            startY: 0

                            PathArc {
                                x: 0
                                y: row.filletSize
                                radiusX: row.filletSize
                                radiusY: row.filletSize
                                direction: PathArc.Clockwise
                            }
                            PathLine {
                                x: 0
                                y: row.filletSize + row.seamBleed
                            }
                            PathLine {
                                x: row.filletSize
                                y: row.filletSize + row.seamBleed
                            }
                            PathLine {
                                x: row.filletSize
                                y: 0
                            }
                        }
                    }

                    Shape {
                        LayoutMirroring.enabled: false
                        x: tab.width
                        y: tab.height - row.filletSize
                        width: row.filletSize
                        height: row.filletSize + row.seamBleed
                        opacity: Math.min(1, tab.entry * 2)
                        visible: tab.joined && row.filletSize > 0
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: 0
                            fillColor: tab.color
                            startX: 0
                            startY: 0

                            PathArc {
                                x: row.filletSize
                                y: row.filletSize
                                radiusX: row.filletSize
                                radiusY: row.filletSize
                                direction: PathArc.Counterclockwise
                            }
                            PathLine {
                                x: row.filletSize
                                y: row.filletSize + row.seamBleed
                            }
                            PathLine {
                                x: 0
                                y: row.filletSize + row.seamBleed
                            }
                            PathLine {
                                x: 0
                                y: 0
                            }
                        }
                    }

                    Rectangle {
                        LayoutMirroring.enabled: false
                        x: row.LayoutMirroring.enabled ? -(row.tabSpacing + width) / 2 : tab.width + (row.tabSpacing - width) / 2
                        y: (row.contentHeight - height) / 2
                        width: Style.dividerWidth
                        height: Style.iconSizeSmall
                        color: Style.outlineVariant
                        opacity: 0.6
                        visible: row.connected && !tab.current && tab.index < tabRepeater.count - 1 && (tab.index + 1) !== row.currentIndex && row.draggingIndex < 0
                    }

                    // No ripple: it would fill only the inset layer while the selected tab grows its fillets.
                    // The joined tab is already the toolbar's surface, so an inset tint would float it off the toolbar.
                    StateLayer {
                        control: tab
                        anchors.bottomMargin: row.connected ? row.tabHeight - row.contentHeight : 0
                        enableRipple: !row.connected && Style.enableRippleEffects
                        bottomLeftRadius: row.connected ? row.tabRadius : tab.bottomLeftRadius
                        bottomRightRadius: row.connected ? row.tabRadius : tab.bottomRightRadius
                        hovered: !tab.joined && tab.hovered
                        focused: !tab.joined && tab.visualFocus
                        isPressed: !tab.joined && tab.down
                        stateColor: tab.contentColor
                        tooltipText: tab.tooltip || (titleText.truncated ? tab.title : null)
                    }

                    FocusRing {
                        visible: tab.visualFocus
                    }

                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onTapped: row.closeRequested(tab.index)
                    }

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onTapped: eventPoint => tab.requestMenu(eventPoint.position)
                    }

                    Item {
                        width: parent.width
                        height: row.contentHeight
                        clip: true
                        opacity: Math.min(1, tab.entry * 2)

                        Row {
                            id: leading

                            anchors.left: parent.left
                            anchors.leftMargin: Style.spacingM
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Style.spacingS
                            visible: tab.marked || tab.iconName !== ""

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Style.spacingXS + Style.spacingXXS
                                height: width
                                radius: height / 2
                                color: row.connected && tab.current ? Style.primary : tab.contentColor
                                visible: tab.marked
                            }

                            DIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: tab.iconName
                                size: Style.iconSizeMedium
                                color: tab.contentColor
                                visible: tab.iconName !== ""
                            }
                        }

                        StyledText {
                            id: titleText

                            anchors.left: leading.visible ? leading.right : parent.left
                            anchors.leftMargin: leading.visible ? Style.spacingS : Style.spacingM
                            anchors.right: tab.closable ? closeButton.left : parent.right
                            anchors.rightMargin: tab.closable ? Style.spacingXXS : Style.spacingM
                            anchors.verticalCenter: parent.verticalCenter
                            text: tab.title
                            color: tab.contentColor
                            font.pixelSize: Style.fontSizeMedium
                            font.weight: tab.current ? Style.fontWeightMedium : Style.fontWeight
                            horizontalAlignment: Text.AlignLeft
                            wrapMode: Text.NoWrap
                            maximumLineCount: 1
                            elide: Text.ElideRight
                        }

                        DActionButton {
                            id: closeButton

                            anchors.right: parent.right
                            anchors.rightMargin: Style.spacingXS
                            anchors.verticalCenter: parent.verticalCenter
                            visible: tab.closable
                            buttonSize: Math.min(Style.buttonHeightXXS, row.tabHeight - Style.spacingS)
                            iconName: "close"
                            iconSize: Style.iconSizeSmall
                            iconColor: tab.contentColor
                            Accessible.name: I18n.tr("Close Tab", "tooltip on the button closing a tab")
                            onClicked: row.closeRequested(tab.index)
                        }
                    }

                    Behavior on x {
                        enabled: row.draggingIndex >= 0 && !tab.dragging && row.motion

                        DAnim {
                            duration: Style.expressiveDurations.expressiveEffects
                            easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                        }
                    }

                    DragHandler {
                        target: null
                        yAxis.enabled: false
                        enabled: tabRepeater.count > 1
                        onGrabChanged: (transition, point) => {
                            switch (transition) {
                            case PointerDevice.GrabExclusive:
                                row.begin(tab.index, row.logicalX(strapline.mapFromItem(null, point.scenePressPosition.x, 0).x));
                                row.dragTo(row.logicalX(strapline.mapFromItem(null, point.scenePosition.x, 0).x));
                                return;
                            case PointerDevice.UngrabExclusive:
                                row.finish();
                                return;
                            case PointerDevice.CancelGrabExclusive:
                                row.reset();
                                return;
                            }
                        }
                        onCentroidChanged: {
                            if (!active || !tab.dragging)
                                return;
                            row.dragTo(row.logicalX(strapline.mapFromItem(null, centroid.scenePosition.x, 0).x));
                        }
                    }
                }
            }
        }
    }

    DActionButton {
        id: addButton

        anchors.left: strip.right
        anchors.leftMargin: strapline.width > 0 ? row.buttonMargin : 0
        y: row.contentCenter - height / 2
        visible: row.addButtonVisible
        focusPolicy: Qt.TabFocus
        buttonSize: Style.buttonHeightXS
        iconName: "add"
        iconSize: Style.iconSizeMedium
        iconColor: Style.onSurfaceVariant
        tooltipText: row.addTooltip || null
        Accessible.name: row.addTooltip || I18n.tr("New Tab", "tooltip on the button opening a new tab")
        onClicked: row.addRequested()
    }
}
