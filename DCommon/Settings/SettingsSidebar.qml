pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

// The section list of a settings view, under a search field that swaps it for matching rows.
Item {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    // [[{id, icon, title, hint, accent}]], one inner list per card
    property var groups: []
    property var currentPage: null
    // Same fields as a page; the host gets the picked entry back as is
    property var results: []
    property bool vimKeys: false
    property real topInset: SettingsMetrics.paneMargin
    property real sideInset: SettingsMetrics.paneMargin
    property alias query: searchField.text

    readonly property bool searching: query.trim() !== ""
    readonly property var pages: [].concat(...groups)
    property int resultIndex: 0
    property bool resultStepped: false

    signal pageRequested(var page)
    signal resultRequested(var result, bool keyboard)

    function focusSearch() {
        searchField.forceActiveFocus();
    }

    function clearSearch() {
        if (query === "")
            return false;
        query = "";
        return true;
    }

    function rowAt(index) {
        for (let group = 0; group < groupRepeater.count; group++) {
            const rows = groupRepeater.itemAt(group).rows;
            if (index < rows.count)
                return rows.itemAt(index);
            index -= rows.count;
        }
        return null;
    }

    function currentRow() {
        return rowAt(Math.max(0, pages.findIndex(page => page.id === currentPage)));
    }

    function reveal(row) {
        const top = row.mapToItem(list.contentItem, 0, 0).y;
        list.revealRange(top - Style.spacingS, top + row.height + Style.spacingS);
    }

    function stepResult(delta) {
        if (results.length === 0)
            return;
        resultStepped = true;
        resultIndex = Math.max(0, Math.min(results.length - 1, resultIndex + delta));
        reveal(resultRepeater.itemAt(resultIndex));
    }

    function step(delta) {
        if (searching) {
            stepResult(delta);
            return;
        }
        const focused = pages.findIndex((page, index) => rowAt(index).activeFocus);
        if (focused < 0) {
            currentRow()?.forceActiveFocus(Qt.TabFocusReason);
            return;
        }
        if (focused + delta < 0) {
            focusSearch();
            return;
        }
        rowAt(Math.min(pages.length - 1, focused + delta)).forceActiveFocus(Qt.TabFocusReason);
    }

    function pickResult(result, keyboard) {
        resultRequested(result, keyboard);
        query = "";
        if (!keyboard && visible && enabled)
            currentRow()?.focusFromPointer();
    }

    function stepForKey(key) {
        switch (key) {
        case Qt.Key_Down:
            return 1;
        case Qt.Key_Up:
            return -1;
        case Qt.Key_J:
            return vimKeys ? 1 : 0;
        case Qt.Key_K:
            return vimKeys ? -1 : 0;
        }
        return 0;
    }

    onResultsChanged: {
        resultIndex = 0;
        resultStepped = false;
    }
    onSearchingChanged: list.contentY = 0

    Keys.onPressed: event => {
        if ((event.modifiers & ~Qt.KeypadModifier) !== Qt.NoModifier)
            return;
        const delta = stepForKey(event.key);
        if (delta === 0)
            return;
        step(delta);
        event.accepted = true;
    }

    implicitWidth: SettingsMetrics.sidebarWidth

    // Rows scroll away behind the search field
    DEdgeFade {
        target: list
        anchors.left: list.left
        anchors.right: list.right
        anchors.bottom: list.top
        height: SettingsMetrics.searchBarGap + searchField.height / 2
    }

    DSearchField {
        id: searchField

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root.topInset
        anchors.leftMargin: root.sideInset
        anchors.rightMargin: root.sideInset
        placeholderText: I18n.tr("Search settings", "placeholder in the settings search field")
        keyForwardTargets: [fieldKeys]
        onAccepted: {
            const result = root.results[root.resultIndex];
            if (root.searching && result)
                root.pickResult(result, true);
        }

        Item {
            id: fieldKeys

            readonly property bool hasResults: root.searching && root.results.length > 0

            Keys.onDownPressed: root.step(1)
            Keys.onUpPressed: root.stepResult(-1)
            // Key handlers accept by default; with nothing to step through, focus moves on and Escape reaches the host
            Keys.onTabPressed: event => {
                event.accepted = hasResults || !root.searching;
                root.step(1);
            }
            Keys.onBacktabPressed: event => {
                event.accepted = hasResults;
                root.stepResult(-1);
            }
            Keys.onEscapePressed: event => event.accepted = root.clearSearch()
        }
    }

    DFlickable {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: searchField.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: SettingsMetrics.searchBarGap
        clip: true
        fadeEdges: false
        contentWidth: width
        contentHeight: column.height

        Column {
            id: column

            readonly property real rowWidth: width - root.sideInset * 2

            width: parent.width
            leftPadding: root.sideInset
            rightPadding: root.sideInset
            bottomPadding: SettingsMetrics.paneMargin
            spacing: SettingsMetrics.sidebarGroupGap

            RowGroup {
                visible: root.searching && root.results.length > 0

                Repeater {
                    id: resultRepeater

                    model: root.searching ? root.results : []

                    SettingsSidebarItem {
                        required property var modelData
                        required property int index

                        activeFocusOnTab: false
                        iconName: modelData.icon ?? ""
                        title: modelData.title
                        hint: modelData.hint ?? ""
                        accent: modelData.accent ?? ""
                        highlighted: root.resultIndex === index
                        highlightRing: root.resultStepped
                        isFirstInGroup: index === 0
                        isLastInGroup: index === root.results.length - 1
                        onClicked: keyboard => root.pickResult(modelData, keyboard)
                    }
                }
            }

            StyledText {
                width: column.rowWidth
                visible: root.searching && root.results.length === 0
                topPadding: Style.spacingM
                text: I18n.tr("No matches")
                font.pixelSize: Style.fontSizeSmall
                color: Style.surfaceVariantText
                horizontalAlignment: Text.AlignHCenter
            }

            Repeater {
                id: groupRepeater

                model: root.groups

                RowGroup {
                    id: group

                    required property var modelData
                    readonly property alias rows: pageRepeater

                    visible: !root.searching

                    Repeater {
                        id: pageRepeater

                        model: group.modelData

                        SettingsSidebarItem {
                            id: pageRow

                            required property var modelData
                            required property int index

                            iconName: modelData.icon ?? ""
                            title: modelData.title
                            hint: modelData.hint ?? ""
                            accent: modelData.accent ?? ""
                            active: root.currentPage === modelData.id
                            isFirstInGroup: index === 0
                            isLastInGroup: index === group.modelData.length - 1
                            onActiveFocusChanged: {
                                if (activeFocus)
                                    root.reveal(pageRow);
                            }
                            onClicked: root.pageRequested(modelData.id)
                        }
                    }
                }
            }
        }
    }

    component RowGroup: Item {
        default property alias content: rowColumn.data

        width: column.rowWidth
        height: rowColumn.height

        Column {
            id: rowColumn

            width: parent.width
            spacing: SettingsMetrics.groupGap
        }

        Rectangle {
            anchors.fill: parent
            radius: Style.groupedListOuterRadius
            color: "transparent"
            border.width: SettingsMetrics.groupFrameWidth
            border.color: Style.outlineMedium
            visible: border.width > 0
        }
    }
}
