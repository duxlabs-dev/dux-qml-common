import QtQuick
import qs.DCommon.Common

Item {
    id: root

    // Set by the menu when this separates nothing, e.g. it ends the menu.
    property bool collapsed: false

    readonly property FileMenuRows rowContainer: {
        for (let item = parent; item; item = item.parent) {
            if (item instanceof FileMenuRows)
                return item;
        }
        return null;
    }
    readonly property bool segmented: rowContainer?.segmented ?? false

    width: parent?.width ?? 0
    height: {
        if (collapsed)
            return 0;
        // The cards end an inset past the rows on both sides
        return segmented ? Style.groupedListGap + rowContainer.inset * 2 : FileBrowserMetrics.menuDividerHeight;
    }

    onRowContainerChanged: rowContainer?.scheduleEdges()
    onVisibleChanged: rowContainer?.scheduleEdges()

    Rectangle {
        anchors.centerIn: parent
        visible: !root.collapsed && !root.segmented
        width: parent.width - Style.spacingM * 2
        height: Style.dividerWidth
        color: Style.outlineVariant
    }
}
