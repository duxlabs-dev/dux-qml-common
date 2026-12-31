pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets
import "PathCompletion.js" as PathCompletion

Item {
    id: bar

    property string currentPath: ""
    property string placeTitle: ""
    property bool pathEditing: false
    property string filterText: ""
    property bool resultsActive: false
    property bool searchable: true
    property bool showsResults: true
    property string searchRoot: currentPath
    property var searchOptions: ({})
    property var backend: Host.files
    property var folderJump: null
    property string status: ""
    property string shortStatus: ""
    property real leadRoom: 0
    property real tailRoom: 0
    property string placeholderText: I18n.tr("Search...")
    property color chipColor: Style.chipSurface

    property bool forced: false
    property bool suggesting: false
    property var matches: []

    readonly property alias pathSlot: pathSlot
    readonly property bool searchFocused: search.inputFocused
    readonly property bool searching: forced || searchFocused || flyout.visible || (filterText !== "" && !resultsActive)
    readonly property bool engaged: searching || pathEditing
    readonly property bool canSearch: searchable && searchRoot !== "" && typeof backend?.search === "function"
    readonly property string typed: search.displayText.trim()
    readonly property real statusRoom: Math.min(width * FileBrowserMetrics.pathStatusShare, width - FileBrowserMetrics.pathReservedWidth)
    readonly property string shownStatus: {
        if (Math.ceil(statusMetrics.advanceWidth) <= statusRoom)
            return status;
        return Math.ceil(shortStatusMetrics.advanceWidth) <= statusRoom ? shortStatus : "";
    }
    readonly property var rows: {
        if (!searchFocused || !suggesting)
            return [];
        if (typed === "")
            return (folderJump?.top(FileBrowserMetrics.suggestionRows, currentPath) ?? []).map(match => PathCompletion.row(match, "visited"));
        return canSearch ? (showsResults ? [queryRow(typed)] : []).concat(matches) : [];
    }

    signal filterChanged(string text)
    signal searchRequested(string query)
    signal searchCleared
    signal resultsRequested
    signal folderRequested(string path)
    signal matchRequested(var entry)

    function focusSearch() {
        forced = true;
        suggesting = true;
        search.forceActiveFocus();
        search.selectAll();
    }

    function focusFilter() {
        forced = true;
        search.forceActiveFocus();
        search.cursorPosition = search.text.length;
    }

    function openFilter(text) {
        search.text = filterText + text;
        focusFilter();
    }

    function clearSearch() {
        search.clear();
        searchCleared();
    }

    function queryRow(query) {
        return {
            "path": "",
            "kind": "query",
            "icon": "search",
            "name": I18n.tr("Search for “%1”", "first row of the search suggestions, runs the full search").arg(query),
            "hint": "",
            "nameMarks": [],
            "hintMarks": []
        };
    }

    function matchRow(entry) {
        const at = entry.name.toLowerCase().indexOf(typed.toLowerCase());
        const parent = FilePaths.parentOf(entry.path);
        return {
            "path": entry.path,
            "kind": "match",
            "iconName": entry.iconName,
            "isDir": entry.isDir,
            "name": entry.name,
            "hint": parent === searchRoot ? "" : FilePaths.baseName(parent),
            "nameMarks": at < 0 ? [] : [[at, at + typed.length]],
            "hintMarks": []
        };
    }

    function takeMatches(model) {
        const found = [];
        for (let i = 0; i < model.count; i++)
            found.push(matchRow(model.entries.get(i)));
        matches = found;
    }

    function choose(row) {
        switch (row.kind) {
        case "query":
            searchRequested(typed);
            return;
        case "visited":
            folderRequested(row.path);
            return;
        default:
            matchRequested({
                "path": row.path,
                "isDir": row.isDir
            });
        }
    }

    onFilterTextChanged: {
        if (search.displayText === filterText)
            return;
        if (search.composing)
            Qt.inputMethod.reset();
        search.text = filterText;
    }
    onRowsChanged: {
        const visited = rows.filter(row => row.kind === "visited").map(row => row.path);
        if (visited.length > 0 && typeof folderJump?.verify === "function")
            folderJump.verify(visited);
    }

    implicitHeight: FileBrowserMetrics.controlSize

    component Measure: StyledTextMetrics {
        font.pixelSize: Style.fontSizeSmall
    }

    Measure {
        id: statusMetrics

        text: bar.status
    }

    Measure {
        id: shortStatusMetrics

        text: bar.shortStatus
    }

    Loader {
        id: matcher

        active: bar.searchFocused && bar.suggesting && bar.canSearch && bar.typed !== ""
        onLoaded: matchSettle.restart()
        onActiveChanged: {
            if (!active)
                bar.matches = [];
        }
        sourceComponent: Item {
            readonly property SearchModel model: SearchModel {
                id: matchModel

                backend: bar.backend
                thumbnailsEnabled: false
                onListed: bar.takeMatches(matchModel)
                onFinished: bar.takeMatches(matchModel)
            }

            function run() {
                model.rootPath = bar.searchRoot;
                model.query = bar.typed;
                model.options = Object.assign({}, bar.searchOptions, {
                    "limit": FileBrowserMetrics.suggestionRows - 1
                });
                model.start();
            }
        }
    }

    Timer {
        id: matchSettle

        interval: FileBrowserMetrics.settleInterval
        onTriggered: matcher.item?.run()
    }

    Rectangle {
        anchors.fill: parent
        visible: !bar.engaged
        radius: Style.fullRadius(width, height)
        color: Style.foregroundColor(bar.chipColor, Style.isFloatingWindow(bar))
    }

    Item {
        id: pathSlot

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: bar.pathEditing ? parent.right : trailing.left
        visible: !bar.searching
    }

    StyledText {
        anchors.left: parent.left
        anchors.right: trailing.left
        anchors.leftMargin: FileBrowserMetrics.pathTextInset
        anchors.rightMargin: Style.spacingS
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.placeTitle !== "" && !bar.engaged
        text: bar.placeTitle
        color: Style.surfaceText
        font.pixelSize: Style.fontSizeMedium
        font.weight: Style.fontWeightMedium
        horizontalAlignment: Text.AlignLeft
        wrapMode: Text.NoWrap
        elide: Text.ElideMiddle
    }

    Row {
        id: trailing

        anchors.right: parent.right
        anchors.rightMargin: FileBrowserMetrics.pathInset
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: !bar.engaged
        spacing: FileBrowserMetrics.pathInset

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: Style.spacingXS
            leftPadding: Style.spacingXS
            visible: text !== ""
            text: bar.shownStatus
            color: Style.surfaceVariantText
            font.pixelSize: Style.fontSizeSmall
            wrapMode: Text.NoWrap
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.shownStatus !== ""
            width: Style.dividerWidth
            height: Style.iconSizeSmall
            color: Style.outlineVariant
        }

        DActionButton {
            anchors.verticalCenter: parent.verticalCenter
            focusPolicy: Qt.TabFocus
            buttonSize: FileBrowserMetrics.pathControlSize
            iconSize: Style.iconSizeMedium
            iconColor: Style.surfaceText
            iconName: "search"
            tooltipText: bar.placeholderText
            onClicked: bar.focusSearch()
        }
    }

    DSearchField {
        id: search

        anchors.fill: parent
        visible: bar.searching
        fieldHeight: bar.height
        leftIconSize: Style.iconSizeMedium
        backgroundColor: bar.chipColor
        bottomLeftRadius: radius * (1 - flyout.attachment)
        bottomRightRadius: bottomLeftRadius
        color: Style._blend(Style.foregroundColor(backgroundColor, !usePopupTransparency), flyout.containerColor, flyout.attachment)
        borderWidth: 0
        border.pixelAligned: false
        focusedBorderWidth: Math.max(Style.outlineWidthFocused, Style.focusRingWidth)
        placeholderText: bar.placeholderText
        keyForwardTargets: [bar]
        Keys.onReturnPressed: event => event.accepted = true
        Keys.onEnterPressed: event => event.accepted = true
        onFocusStateChanged: hasFocus => {
            if (hasFocus)
                return;
            bar.forced = false;
            bar.suggesting = false;
        }
        onDisplayTextChanged: {
            flyout.highlightIndex = -1;
            if (matcher.active)
                matchSettle.restart();
            if (displayText !== bar.filterText)
                bar.filterChanged(displayText);
        }
        onAccepted: {
            const picked = flyout.highlightedRow();
            const query = bar.typed;
            commitInputMethod();
            if (picked) {
                bar.choose(picked);
                return;
            }
            if (query !== "")
                bar.searchRequested(query);
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Escape:
            bar.clearSearch();
            break;
        case Qt.Key_Down:
            if (flyout.rows.length > 0) {
                flyout.move(1);
                break;
            }
            if (bar.filterText === "")
                return;
            bar.resultsRequested();
            break;
        case Qt.Key_Up:
            if (flyout.rows.length === 0)
                return;
            flyout.move(-1);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    PathSuggestions {
        id: flyout

        anchorItem: search
        x: Math.max(-bar.leadRoom, Math.min(I18n.isRtl ? search.width - width : 0, search.width + bar.tailRoom - width))
        rows: bar.rows
        visible: bar.rows.length > 0
        onChosen: row => bar.choose(row)
    }
}
