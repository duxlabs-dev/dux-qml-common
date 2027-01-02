pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.DCommon.Common
import qs.DCommon.Widgets

DListView {
    id: list

    property SelectionModel selection: null
    property real iconSize: Style.iconSize
    property int zoom: FileBrowserMetrics.defaultListZoom
    property string renamingPath: ""
    property var cutSet: ({})
    property var childCounts: ({})
    property var columnIds: []
    property var storedWidths: ({})
    property real rowWidth: width
    property bool dragEnabled: true
    property bool dropEnabled: true
    property bool multiSelect: true
    property bool singleClickActivates: false
    property bool chevrons: false
    property string nameHighlight: ""

    readonly property int columnsPerRow: 1
    readonly property bool compact: zoom <= 0
    readonly property real rowHeight: FileBrowserMetrics.listRowHeightFor(iconSize, compact)
    readonly property real rowPitch: rowHeight + spacing
    readonly property real contentOrigin: headerItem ? headerItem.y + headerItem.height : originY
    readonly property real leadingX: I18n.isRtl ? Math.max(0, contentWidth - width) : 0
    property bool atLeading: true

    signal itemClicked(int index, int modifiers)
    signal itemActivated(int index)
    signal itemMiddleClicked(int index)
    signal itemContextMenu(int index, real pointX, real pointY, int modifiers)
    signal itemDragStarted(int index)
    signal itemDropped(int index, var drop)
    signal itemSpringLoaded(int index)
    signal itemHovered(int index)
    signal itemUnhovered(int index)
    signal renameSubmitted(string path, string name)
    signal renameCancelled
    signal renameDismissed

    function columnWidth(id) {
        return FileColumns.widthFor(id, storedWidths);
    }

    function visibleRange() {
        const first = Math.floor((contentY - contentOrigin) / rowPitch);
        const last = Math.floor((contentY - contentOrigin + height) / rowPitch);
        return [Math.max(0, first), Math.min(count - 1, last)];
    }

    function indicesIn(rect) {
        const first = Math.max(0, Math.floor((rect.y - contentOrigin) / rowPitch));
        const last = Math.min(count - 1, Math.floor((rect.y + rect.height - contentOrigin) / rowPitch));
        const out = [];
        for (let i = first; i <= last; i++)
            out.push(i);
        return out;
    }

    onLeadingXChanged: {
        if (atLeading)
            contentX = leadingX;
        atLeading = Math.abs(contentX - leadingX) < 1;
    }
    onContentXChanged: atLeading = Math.abs(contentX - leadingX) < 1

    clip: true
    contentWidth: rowWidth
    sidewaysTarget: list
    interactive: renamingPath === ""
    flickableDirection: rowWidth > width ? Flickable.HorizontalAndVerticalFlick : Flickable.VerticalFlick
    keyNavigationEnabled: false
    activeFocusOnTab: false
    spacing: Style.groupedListGap
    cacheBuffer: Math.max(0, height)
    currentIndex: -1
    reuseItems: false
    add: null

    delegate: FileRow {
        view: list
    }

    WheelHandler {
        enabled: list.wheelEnabled && !list.interactive && list.sidewaysTarget === list
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y === 0 && event.pixelDelta.y === 0)
                list.scrollSideways(event);
        }
    }

    ScrollBar.horizontal: DHorizontalScrollbar {
        targetFlickable: list
    }
}
