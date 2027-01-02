import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

DTextField {
    id: root

    property alias actions: actionSlot.data
    readonly property Item row: parent?.row ?? null
    readonly property int cellCount: Math.max(1, parent?.visibleChildren.length ?? 1)
    readonly property real cellWidth: ((parent?.width ?? 0) - (parent?.spacing ?? 0) * (cellCount - 1)) / cellCount
    readonly property color slotColor: row?.rowColor ?? SettingsMetrics.rowColor
    readonly property bool leftEdge: x < 1
    readonly property bool rightEdge: x + width > (parent?.width ?? 0) - 1

    embedded: true
    labelScaleLimit: parent?.labelScale ?? 1
    width: cellWidth
    height: parent?.cellHeight ?? implicitHeight
    fieldHeight: SettingsMetrics.rowMinHeight
    contentPadding: SettingsMetrics.rowPaddingH
    rightAccessoryWidth: actionSlot.width > 0 ? actionSlot.width + Style.spacingL : 0
    topLeftRadius: leftEdge ? row?.topLeftRadius ?? 0 : SettingsMetrics.groupInnerRadius
    bottomLeftRadius: leftEdge ? row?.bottomLeftRadius ?? 0 : SettingsMetrics.groupInnerRadius
    topRightRadius: rightEdge ? row?.topRightRadius ?? 0 : SettingsMetrics.groupInnerRadius
    bottomRightRadius: rightEdge ? row?.bottomRightRadius ?? 0 : SettingsMetrics.groupInnerRadius

    Row {
        id: actionSlot

        anchors.right: parent.right
        anchors.rightMargin: root.contentPadding
        y: (root.height - height) / 2
        spacing: Style.spacingS
    }

    Rectangle {
        z: -1
        anchors.fill: parent
        visible: root.row?.split ?? false
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.row?.highlighted ? Style.blend(root.slotColor, Style.primary, SettingsMetrics.highlightBlend) : root.slotColor
        border.width: SettingsMetrics.groupEdgeWidth
        border.color: Style.outlineMedium
    }

    Rectangle {
        y: SettingsMetrics.rowPaddingV
        width: Style.dividerWidth
        height: root.height - SettingsMetrics.rowPaddingV * 2
        color: SettingsMetrics.groupDividerColor
        visible: SettingsMetrics.continuousGroups && !root.leftEdge
    }
}
