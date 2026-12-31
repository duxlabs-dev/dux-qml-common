import QtQuick
import qs.DCommon.Common

Rectangle {
    id: segment

    property bool first: false
    property bool last: false

    readonly property real topRadius: first ? FileBrowserMetrics.paneRadius : Style.groupedListInnerRadius
    readonly property real bottomRadius: last ? FileBrowserMetrics.paneRadius : Style.groupedListInnerRadius

    anchors.left: parent.left
    anchors.right: parent.right
    color: Style.foregroundColor(Style.cardSurface, Style.isFloatingWindow(segment))
    topLeftRadius: topRadius
    topRightRadius: topRadius
    bottomLeftRadius: bottomRadius
    bottomRightRadius: bottomRadius
}
