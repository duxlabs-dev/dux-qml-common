pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

Item {
    id: root

    readonly property bool isSettingsGroup: true
    default property alias content: host.data
    property real spacing: SettingsMetrics.groupGap
    property real customPaddingH: SettingsMetrics.rowPaddingH
    property real customPaddingV: SettingsMetrics.rowPaddingV
    property bool highlighted: false
    property color slotColor: parent?.isSettingsGroupHost ? parent.slotColor : SettingsMetrics.rowColor
    property var slots: []
    property bool layingOut: false
    property bool layoutReady: false
    property bool layoutQueued: false

    width: parent?.width ?? 0
    implicitHeight: 0
    height: implicitHeight

    onWidthChanged: root.layout()
    onSpacingChanged: root.layout()
    onCustomPaddingHChanged: root.layout()
    onCustomPaddingVChanged: root.layout()
    onVisibleChanged: layout()
    Component.onCompleted: {
        layoutReady = true;
        layout();
    }
    Component.onDestruction: {
        layoutReady = false;
        layoutQueued = false;
    }

    function isRowContainer(c) {
        const kids = c.visibleChildren;
        if (!kids || kids.length === 0)
            return false;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].isSettingsRow !== true && typeof kids[i].itemAt !== "function")
                return false;
        }
        return true;
    }

    function sameSlots(a, b) {
        if (a.length !== b.length)
            return false;
        for (let i = 0; i < a.length; i++) {
            if (a[i].item !== b[i].item || a[i].y !== b[i].y || a[i].height !== b[i].height || a[i].transparent !== b[i].transparent)
                return false;
        }
        return true;
    }

    // Rows added or removed by a Repeater change children, visibility and heights once each; lay out once per turn
    function queueLayout() {
        if (layoutQueued || layingOut)
            return;
        layoutQueued = true;
        polishPoke.width = polishPoke.width === 0 ? 1 : 0;
        Qt.callLater(root.flushLayout);
    }

    function flushLayout() {
        if (layoutQueued)
            layout();
    }

    function layout() {
        layoutQueued = false;
        if (!layoutReady || !visible || layingOut)
            return;
        layingOut = true;
        const items = [];
        for (let i = 0; i < host.children.length; i++) {
            const c = host.children[i];
            if (!c.visible || (c.isSettingsRow !== true && typeof c.itemAt === "function"))
                continue;
            if (c.isSettingsRow === true) {
                items.push(c);
                continue;
            }
            if (c.height <= 1 && c.children.length === 0 && c.border !== undefined) {
                c.height = 0;
                continue;
            }
            if (c.height <= 0)
                continue;
            items.push(c);
        }
        let y = 0;
        const next = [];
        for (let i = 0; i < items.length; i++) {
            const c = items[i];
            const container = c.isSettingsRow !== true && isRowContainer(c);
            const custom = c.isSettingsRow !== true && !container;
            const top = y;
            if (custom) {
                c.x = customPaddingH;
                c.width = root.width - customPaddingH * 2;
                c.y = top + customPaddingV;
            } else {
                c.x = 0;
                c.width = root.width;
                c.y = top;
            }
            const h = c.height + (custom ? customPaddingV * 2 : 0);
            next.push({
                "item": c,
                "y": top,
                "height": h,
                "transparent": c.transparentSlot === true || container
            });
            y += h + spacing;
        }
        if (!sameSlots(slots, next)) {
            if (slotModel.count > next.length)
                slotModel.remove(next.length, slotModel.count - next.length);
            slots = next;
            while (slotModel.count < next.length)
                slotModel.append({});
        }
        implicitHeight = Math.max(0, y - spacing);
        layingOut = false;
    }

    // Flushes in the polish pass, before the frame syncs; Qt.callLater covers a window that isn't rendering
    Row {
        visible: false
        onPositioningComplete: root.flushLayout()

        Item {
            id: polishPoke

            height: 1
        }
    }

    // An integer model would rebuild every slot and tracker each time the row count changes
    ListModel {
        id: slotModel
    }

    ListModel {
        id: trackerModel
    }

    Repeater {
        model: slotModel

        Rectangle {
            required property int index
            // A removed slot's index is -1 until Qt deletes it
            readonly property var slot: root.slots[index] ?? ({
                    "y": 0,
                    "height": 0,
                    "transparent": true
                })
            readonly property bool first: index === 0
            readonly property bool last: index === root.slots.length - 1

            z: -1
            x: 0
            y: slot.y
            width: root.width
            height: slot.height
            visible: !slot.transparent
            topLeftRadius: first ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
            topRightRadius: first ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
            bottomLeftRadius: last ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
            bottomRightRadius: last ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
            color: root.highlighted ? Style.blend(root.slotColor, Style.primary, SettingsMetrics.highlightBlend) : root.slotColor
            border.width: SettingsMetrics.groupEdgeWidth
            border.color: Style.outlineMedium

            Rectangle {
                x: SettingsMetrics.rowPaddingH
                width: parent.width - SettingsMetrics.rowPaddingH * 2
                height: Style.dividerWidth
                visible: SettingsMetrics.continuousGroups && !parent.first
                color: SettingsMetrics.groupDividerColor
            }

            Behavior on color {
                ColorAnimation {
                    duration: SettingsMetrics.fadeDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        z: 1
        radius: Style.groupedListOuterRadius
        color: "transparent"
        border.width: SettingsMetrics.groupFrameWidth
        border.color: Style.outlineMedium
        visible: border.width > 0
    }

    Item {
        id: host

        readonly property bool isSettingsGroupHost: true
        readonly property color slotColor: root.slotColor
        // Once one button group row has to fold under its label, the others fold with it.
        readonly property bool foldButtonGroups: {
            for (let i = 0; i < children.length; i++) {
                if (children[i].visible && children[i].foldsAlone === true)
                    return true;
            }
            return false;
        }

        function isEdge(item, first) {
            const slot = root.slots[first ? 0 : root.slots.length - 1];
            return slot?.item === item;
        }

        anchors.left: parent.left
        anchors.right: parent.right
        height: root.implicitHeight

        onChildrenChanged: {
            if (trackerModel.count > children.length)
                trackerModel.remove(children.length, trackerModel.count - children.length);
            while (trackerModel.count < children.length)
                trackerModel.append({});
            root.queueLayout();
        }
    }

    Instantiator {
        model: trackerModel

        QtObject {
            required property int index
            readonly property Item child: host.children[index] ?? null
            readonly property bool childVisible: child?.visible ?? false
            readonly property real childHeight: child?.height ?? 0

            onChildVisibleChanged: root.queueLayout()
            onChildHeightChanged: root.queueLayout()
        }
    }
}
