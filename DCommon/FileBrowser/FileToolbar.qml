pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

Item {
    id: toolbar

    property bool backEnabled: false
    property bool forwardEnabled: false
    property bool upEnabled: false
    property bool showSidebarToggle: false
    property bool sidebarShown: false
    property bool showNewFolder: false
    property bool newFolderEnabled: true
    property bool showSplit: false
    property bool splitView: false
    property bool showPreview: false
    property bool previewOpen: false
    property bool previewAvailable: true
    property bool hiddenShown: false
    property bool allowColumns: true
    property string viewMode: "list"
    property int zoomLevel: 0
    property var sortKeys: defaultSortKeys
    property string sortKey: "name"
    property bool sortDescending: false
    property alias viewRows: viewMenu.rows
    default property alias trailingItems: trailing.data

    property alias currentPath: searchBar.currentPath
    property alias placeTitle: searchBar.placeTitle
    property alias pathEditing: searchBar.pathEditing
    property alias filterText: searchBar.filterText
    property alias resultsActive: searchBar.resultsActive
    property alias searchable: searchBar.searchable
    property alias showsResults: searchBar.showsResults
    property alias searchRoot: searchBar.searchRoot
    property alias searchOptions: searchBar.searchOptions
    property alias searchPlaceholder: searchBar.placeholderText
    property alias backend: searchBar.backend
    property alias folderJump: searchBar.folderJump
    property alias status: searchBar.status
    property alias shortStatus: searchBar.shortStatus

    readonly property alias viewMenu: viewMenu
    readonly property alias pathSlot: searchBar.pathSlot
    readonly property alias searchFocused: searchBar.searchFocused
    readonly property var defaultSortKeys: [
        {
            "key": "name",
            "icon": "sort_by_alpha",
            "label": I18n.tr("Name", "file browser sort criterion option")
        },
        {
            "key": "size",
            "icon": "straighten",
            "label": I18n.tr("Size", "file browser sort criterion option")
        },
        {
            "key": "mtime",
            "icon": "history",
            "label": I18n.tr("Modified", "file browser sort criterion option")
        },
        {
            "key": "type",
            "icon": "category",
            "label": I18n.tr("Type", "file browser sort criterion option")
        }
    ]
    readonly property var viewModes: [
        {
            "value": "grid",
            "icon": "grid_view",
            "label": I18n.tr("Grid view", "file browser toolbar button switching to the grid")
        },
        {
            "value": "list",
            "icon": "view_list",
            "label": I18n.tr("List view", "file browser toolbar button switching to the list")
        },
        {
            "value": "columns",
            "icon": "view_column",
            "label": I18n.tr("Column view", "file browser toolbar button switching to the columns")
        }
    ].filter(mode => allowColumns || mode.value !== "columns")
    readonly property string viewLabel: I18n.tr("View", "file browser toolbar button choosing how items are shown")
    readonly property string sortLabel: I18n.tr("Sort By", "file browser sort menu section header")
    readonly property string splitLabel: I18n.tr("Split view", "file browser toolbar button showing a second pane")
    readonly property var currentViewMode: viewModes.find(mode => mode.value === viewMode) ?? viewModes[0]

    readonly property real slot: FileBrowserMetrics.controlSize + FileBrowserMetrics.controlSpacing
    readonly property int leadingCount: 3 + (showSidebarToggle ? 1 : 0) + (showNewFolder ? 1 : 0)
    readonly property int foldableCount: 2 + (showSplit ? 1 : 0)
    readonly property real fixedWidth: leadingCount * slot + (trailing.width > 0 ? trailing.width + FileBrowserMetrics.controlSpacing : 0)
    readonly property bool folded: width - fixedWidth - foldableCount * slot < FileBrowserMetrics.toolbarFoldBelow
    readonly property bool barTakesAll: searchBar.engaged && width - fixedWidth - slot < FileBrowserMetrics.suggestionMinWidth
    readonly property real minimumWidth: fixedWidth + slot + FileBrowserMetrics.pathMinWidth

    signal sidebarToggled
    signal backRequested
    signal forwardRequested
    signal upRequested
    signal newFolderRequested
    signal splitToggled
    signal previewToggled
    signal hiddenToggled
    signal viewModeSelected(string mode)
    signal zoomRequested(int level)
    signal sortKeySelected(string key)
    signal sortDirectionSelected(bool descending)
    signal filterChanged(string text)
    signal searchRequested(string query)
    signal searchCleared
    signal resultsRequested
    signal folderRequested(string path)
    signal matchRequested(var entry)

    function focusSearch() {
        searchBar.focusSearch();
    }

    function focusFilter() {
        searchBar.focusFilter();
    }

    function openFilter(text) {
        searchBar.openFilter(text);
    }

    function clearSearch() {
        searchBar.clearSearch();
    }

    function barContains(x, y) {
        return searchBar.contains(searchBar.mapFromItem(toolbar, x, y));
    }

    function cycleSortKey() {
        const index = sortKeys.findIndex(entry => entry.key === sortKey);
        sortKeySelected(sortKeys[(index + 1) % sortKeys.length].key);
    }

    function toggleMenu(menu, button) {
        if (menu.visible) {
            menu.close();
            return;
        }
        // Opened beside another menu it was placed by hand, so the bindings are set again.
        menu.x = Qt.binding(() => button.mapToItem(toolbar, 0, 0).x + (I18n.isRtl ? 0 : button.width - menu.width));
        menu.y = Qt.binding(() => toolbar.height + Style.spacingXS);
        menu.open();
    }

    function pick(menu, action) {
        menu.close();
        action();
    }

    implicitHeight: FileBrowserMetrics.controlSize
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    component ToolButton: DActionButton {
        anchors.verticalCenter: parent?.verticalCenter
        focusPolicy: Qt.TabFocus
        buttonSize: FileBrowserMetrics.controlSize
        iconSize: Style.iconSizeMedium
        iconColor: Style.surfaceText
    }

    component NavButton: ToolButton {
        iconColor: Style.onSecondaryContainer
        backgroundColor: Style.foregroundColor(Style.secondaryContainer, Style.isFloatingWindow(toolbar))
    }

    Row {
        id: leading

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: !toolbar.barTakesAll
        spacing: FileBrowserMetrics.controlSpacing

        ToolButton {
            visible: toolbar.showSidebarToggle
            iconName: toolbar.sidebarShown ? "menu_open" : "menu"
            tooltipText: I18n.tr("Toggle sidebar", "file browser toolbar button showing or hiding the sidebar")
            onClicked: toolbar.sidebarToggled()
        }

        NavButton {
            enabled: toolbar.backEnabled
            iconName: I18n.isRtl ? "arrow_forward" : "arrow_back"
            Accessible.name: I18n.tr("Back", "tooltip on the button going to the previous location")
            onClicked: toolbar.backRequested()
        }

        NavButton {
            enabled: toolbar.forwardEnabled
            iconName: I18n.isRtl ? "arrow_back" : "arrow_forward"
            Accessible.name: I18n.tr("Forward", "tooltip on the button going to the next location")
            onClicked: toolbar.forwardRequested()
        }

        NavButton {
            enabled: toolbar.upEnabled
            iconName: "arrow_upward"
            tooltipText: I18n.tr("Go to the parent folder", "tooltip on the button going up to the parent folder")
            onClicked: toolbar.upRequested()
        }

        ToolButton {
            visible: toolbar.showSplit && !toolbar.folded
            iconName: "splitscreen_vertical_add"
            iconColor: toolbar.splitView ? Style.onSelectedContainer : Style.surfaceText
            backgroundColor: toolbar.splitView ? Style.selectedColor(Style.isFloatingWindow(toolbar)) : "transparent"
            tooltipText: toolbar.splitLabel
            Accessible.checked: toolbar.splitView
            onClicked: toolbar.splitToggled()
        }

        ToolButton {
            visible: toolbar.showNewFolder
            enabled: toolbar.newFolderEnabled
            iconName: "create_new_folder"
            tooltipText: I18n.tr("New folder", "file browser toolbar button creating a folder")
            onClicked: toolbar.newFolderRequested()
        }
    }

    PathSearchBar {
        id: searchBar

        readonly property bool takesAll: toolbar.barTakesAll

        anchors.left: takesAll ? parent.left : leading.right
        anchors.right: takesAll ? parent.right : actions.left
        anchors.leftMargin: takesAll ? 0 : FileBrowserMetrics.controlSpacing
        anchors.rightMargin: takesAll ? 0 : FileBrowserMetrics.controlSpacing
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        leadRoom: x
        tailRoom: toolbar.width - x - width
        onFilterChanged: text => toolbar.filterChanged(text)
        onSearchRequested: query => toolbar.searchRequested(query)
        onSearchCleared: toolbar.searchCleared()
        onResultsRequested: toolbar.resultsRequested()
        onFolderRequested: path => toolbar.folderRequested(path)
        onMatchRequested: entry => toolbar.matchRequested(entry)
    }

    Row {
        id: actions

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !toolbar.barTakesAll
        spacing: FileBrowserMetrics.controlSpacing

        ToolButton {
            id: viewButton

            visible: !toolbar.folded
            iconName: toolbar.currentViewMode.icon
            tooltipText: toolbar.viewLabel
            onClicked: toolbar.toggleMenu(viewMenu, viewButton)
        }

        ToolButton {
            id: sortButton

            visible: !toolbar.folded
            iconName: "sort"
            tooltipText: toolbar.sortLabel
            onClicked: toolbar.toggleMenu(sortMenu, sortButton)
        }

        ToolButton {
            id: foldButton

            visible: toolbar.folded
            iconName: I18n.isRtl ? "keyboard_double_arrow_left" : "keyboard_double_arrow_right"
            tooltipText: I18n.tr("View and sort", "file browser toolbar button holding the view and sort menus in a narrow window")
            onClicked: toolbar.toggleMenu(foldMenu, foldButton)
        }

        Row {
            id: trailing

            anchors.verticalCenter: parent.verticalCenter
            spacing: FileBrowserMetrics.controlSpacing
        }
    }

    DMenu {
        id: foldMenu

        anchorItem: toolbar

        DMenuItem {
            visible: toolbar.showSplit
            text: toolbar.splitLabel
            iconName: "splitscreen_vertical_add"
            checked: toolbar.splitView
            onClicked: toolbar.pick(foldMenu, () => toolbar.splitToggled())
        }

        DMenuItem {
            id: viewRow

            text: toolbar.viewLabel
            iconName: toolbar.currentViewMode.icon
            submenu: true
            onClicked: foldMenu.openSubmenu(viewMenu, viewRow)
        }

        DMenuItem {
            id: sortRow

            text: toolbar.sortLabel
            iconName: "sort"
            submenu: true
            onClicked: foldMenu.openSubmenu(sortMenu, sortRow)
        }
    }

    DMenu {
        id: viewMenu

        anchorItem: toolbar

        Repeater {
            model: toolbar.viewModes

            DMenuItem {
                required property var modelData

                text: modelData.label
                iconName: modelData.icon
                checked: toolbar.viewMode === modelData.value
                onClicked: toolbar.pick(viewMenu, () => toolbar.viewModeSelected(modelData.value))
            }
        }

        DMenuDivider {}

        DMenuItem {
            id: zoomRow

            text: I18n.tr("Zoom", "file browser menu entry changing the size of the items")
            iconName: "zoom_in"
            shortcutText: `${FileBrowserMetrics.zoomPercent(toolbar.viewMode, toolbar.zoomLevel)}%`
            submenu: true
            onClicked: viewMenu.openSubmenu(zoomMenu, zoomRow)
        }

        DMenuItem {
            visible: toolbar.showPreview
            enabled: toolbar.previewAvailable
            text: I18n.tr("Preview", "file browser menu entry showing or hiding the preview")
            iconName: "preview"
            checked: toolbar.previewOpen && toolbar.previewAvailable
            onClicked: toolbar.pick(viewMenu, () => toolbar.previewToggled())
        }

        DMenuItem {
            text: I18n.tr("Show hidden files", "file browser toolbar toggle")
            iconName: "visibility"
            checked: toolbar.hiddenShown
            onClicked: toolbar.pick(viewMenu, () => toolbar.hiddenToggled())
        }
    }

    DMenu {
        id: zoomMenu

        anchorItem: toolbar

        DMenuItem {
            enabled: toolbar.zoomLevel < FileBrowserMetrics.zoomLevels(toolbar.viewMode) - 1
            text: I18n.tr("Zoom in", "menu entry making the file view bigger")
            iconName: "zoom_in"
            onClicked: toolbar.zoomRequested(toolbar.zoomLevel + 1)
        }

        DMenuItem {
            enabled: toolbar.zoomLevel > 0
            text: I18n.tr("Zoom out", "menu entry making the file view smaller")
            iconName: "zoom_out"
            onClicked: toolbar.zoomRequested(toolbar.zoomLevel - 1)
        }

        DMenuItem {
            enabled: toolbar.zoomLevel !== FileBrowserMetrics.defaultZoom(toolbar.viewMode)
            text: I18n.tr("Default icon size", "keyboard shortcut")
            iconName: "restart_alt"
            onClicked: toolbar.zoomRequested(FileBrowserMetrics.defaultZoom(toolbar.viewMode))
        }
    }

    DMenu {
        id: sortMenu

        anchorItem: toolbar

        Repeater {
            model: toolbar.sortKeys

            DMenuItem {
                required property var modelData

                text: modelData.label
                iconName: modelData.icon
                checked: toolbar.sortKey === modelData.key
                onClicked: toolbar.pick(sortMenu, () => toolbar.sortKeySelected(modelData.key))
            }
        }

        DMenuDivider {}

        DMenuItem {
            text: I18n.tr("Ascending", "file browser sort order option")
            iconName: "arrow_upward"
            checked: !toolbar.sortDescending
            onClicked: toolbar.pick(sortMenu, () => toolbar.sortDirectionSelected(false))
        }

        DMenuItem {
            text: I18n.tr("Descending", "file browser sort order option")
            iconName: "arrow_downward"
            checked: toolbar.sortDescending
            onClicked: toolbar.pick(sortMenu, () => toolbar.sortDirectionSelected(true))
        }
    }
}
