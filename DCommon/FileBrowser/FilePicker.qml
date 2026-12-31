pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

FocusScope {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    // "openFileOrFolder" takes the selected file, else the selected or open folder; accepted() says which.
    property string mode: "open"
    property var filters: []
    property bool multiple: false
    property string defaultName: ""
    property string startPath: ""
    property string bucket: "default"
    property string title: I18n.tr("Select File", "default file browser window title")
    property bool showHeader: true
    property var windowControls: null
    property bool defaultShowHidden: false
    property string defaultViewMode: "list"
    property var backend: Host.files
    property bool autoReset: true

    property string viewMode: defaultViewMode
    property string sortKey: "name"
    property bool sortDescending: false
    property int gridZoom: FileBrowserMetrics.defaultGridZoom
    property int listZoom: FileBrowserMetrics.defaultListZoom
    property bool showSidebar: true
    property bool showHidden: defaultShowHidden

    readonly property bool saving: mode === "save"
    readonly property var selectedFiles: browser.selectedEntries.filter(entry => !entry.isDir)
    readonly property string currentPath: browser.path
    readonly property alias browser: browser
    property alias fileName: nameField.text
    readonly property var capabilities: backend?.capabilities ?? ({})
    readonly property bool compact: width < FileBrowserMetrics.sidebarBreakpoint
    readonly property bool sidebarDocked: showSidebar && !compact
    readonly property string typedTarget: {
        const typed = nameField.text.trim();
        if (typed.startsWith("/") || typed.startsWith("~"))
            return FilePaths.normalize(typed);
        return typed === "" || browser.path === "" ? "" : FilePaths.join(browser.path, typed);
    }
    readonly property bool canAccept: {
        switch (mode) {
        case "save":
            return typedTarget !== "" && FileFormat.validName(FilePaths.baseName(typedTarget));
        case "openFolder":
        case "openFileOrFolder":
            return browser.path !== "";
        default:
            return browser.selectedEntries.length > 0;
        }
    }
    property string _error: ""
    property string _overwriteTarget: ""
    property string _rememberedPath: ""
    property bool _restoring: false
    property bool _motionReady: false
    property var _replyToken: ({
            "stale": false
        })

    signal accepted(var paths, bool folder)
    signal rejected

    function reset() {
        _replyToken.stale = true;
        _replyToken = {
            "stale": false
        };
        const saved = FileBrowserSettings.load(bucket);
        _restoring = true;
        viewMode = saved.viewMode || defaultViewMode;
        sortKey = saved.sortKey;
        sortDescending = saved.sortDesc;
        gridZoom = saved.gridZoom;
        listZoom = saved.listZoom;
        showSidebar = saved.showSidebar;
        showHidden = saved.showHidden ?? defaultShowHidden;
        _error = "";
        _overwriteTarget = "";
        _rememberedPath = "";
        nameField.text = defaultName;
        browser.nameFilter = "";
        browser.restoreState({
            "path": ""
        });
        _restoring = false;
        _openStart(saved.lastPath);
        _focusStart();
    }

    function setViewMode(value) {
        viewMode = value;
        _persist({
            "viewMode": value
        });
    }

    function openMatch(entry) {
        browser.focusBody();
        if (entry.isDir) {
            browser.navigate(entry.path);
            return;
        }
        browser.reveal([entry.path]);
    }

    function setSort(key, descending) {
        sortKey = key;
        sortDescending = descending;
        _persist({
            "sortKey": key,
            "sortDesc": descending
        });
    }

    function setZoom(forMode, level) {
        if (forMode === "grid") {
            gridZoom = level;
            _persist({
                "gridZoom": level
            });
            return;
        }
        listZoom = level;
        _persist({
            "listZoom": level
        });
    }

    function setShowSidebar(value) {
        showSidebar = value;
        _persist({
            "showSidebar": value
        });
    }

    function setShowHidden(value) {
        showHidden = value;
        _persist({
            "showHidden": value
        });
    }

    function activate(entry) {
        _error = "";
        if (entry.isDir) {
            browser.navigate(entry.path);
            return;
        }
        switch (mode) {
        case "openFolder":
            return;
        case "save":
            nameField.text = entry.name;
            _overwriteTarget = entry.path;
            return;
        default:
            _finish([entry.path]);
        }
    }

    function acceptCurrent() {
        if (!canAccept)
            return;
        _error = "";
        const selected = browser.selectedEntries;
        switch (mode) {
        case "save":
            _save(typedTarget);
            return;
        case "openFileOrFolder":
        case "openFolder":
            {
                if (mode === "openFileOrFolder" && selectedFiles.length > 0) {
                    _finishFiles(selectedFiles);
                    return;
                }
                const dirs = selected.filter(entry => entry.isDir);
                _finish([dirs.length === 1 ? dirs[0].path : browser.path], true);
                return;
            }
        default:
            {
                if (selected.length === 1 && selected[0].isDir) {
                    browser.navigate(selected[0].path);
                    return;
                }
                if (selectedFiles.length > 0)
                    _finishFiles(selectedFiles);
            }
        }
    }

    function _finishFiles(entries) {
        const paths = entries.map(entry => entry.path);
        _finish(multiple ? paths : [paths[0]]);
    }

    function createFolder(name) {
        const target = FilePaths.join(browser.path, name.trim());
        newFolderDialog.opened = false;
        _focusStart();
        backend.mkdir(target, _reply(result => {
            if (result.error) {
                root._error = FileFormat.operationError(result.code, result.error);
                return;
            }
            browser.navigate(result.path || target);
        }));
    }

    function renameItem(target, name) {
        backend.rename(target, name, _reply(result => {
            if (!result.error)
                return;
            root._error = FileFormat.operationError(result.code, result.error);
        }));
    }

    function trashItems(paths) {
        backend.trash(paths, _reply(result => {
            const failed = result.failed ?? [];
            if (result.error || failed.length > 0)
                root._error = FileFormat.operationError(result.code ?? failed[0]?.code ?? "", result.error ?? failed[0]?.error ?? "");
        }));
    }

    function focusSearch() {
        topbar.focusSearch();
    }

    function _focusFirstMatch() {
        browser.focusBody();
        if (browser.directory.count > 0)
            browser.body.jumpTo(0, Qt.NoModifier);
    }

    function _save(target) {
        if (!backend?.connected) {
            _finish([target]);
            return;
        }
        backend.stat(target, _reply(result => {
            if (result.error) {
                if (result.code === "ENOENT") {
                    root._finish([target]);
                    return;
                }
                root._error = FileFormat.operationError(result.code, result.error);
                return;
            }
            if (result.entry?.isDir) {
                nameField.text = "";
                browser.navigate(target);
                return;
            }
            root._overwriteTarget = target;
        }));
    }

    function _finish(paths, folder = false) {
        _rememberPath();
        accepted(paths, folder);
    }

    function _rememberPath() {
        if (browser.path === "" || browser.path === _rememberedPath)
            return;
        _rememberedPath = browser.path;
        _persist({
            "lastPath": browser.path
        });
    }

    function _persist(patch) {
        if (_restoring)
            return;
        FileBrowserSettings.save(bucket, patch);
    }

    function _openStart(lastPath) {
        const fallback = lastPath || browser.homePath;
        const start = FilePaths.normalize(startPath);
        if (start === "") {
            browser.navigate(fallback);
            return;
        }
        if (!backend?.connected) {
            browser.reveal(start);
            return;
        }
        backend.stat(start, _reply(result => {
            if (result.error) {
                browser.navigate(fallback);
                return;
            }
            if (result.entry?.isDir) {
                browser.navigate(start);
                return;
            }
            browser.reveal(start);
        }));
    }

    function _reply(callback) {
        const token = _replyToken;
        return result => {
            if (!token.stale)
                callback(result);
        };
    }

    function _focusStart() {
        if (saving) {
            nameField.forceActiveFocus();
            nameField.selectAll();
            return;
        }
        browser.focusBody();
    }

    Keys.onPressed: event => {
        const control = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        switch (event.key) {
        case Qt.Key_Escape:
            if (browser.nameFilter !== "") {
                topbar.clearSearch();
                break;
            }
            root.rejected();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            {
                if (!browser.body.activeFocus || event.isAutoRepeat)
                    return;
                const entry = browser.currentEntry;
                if (entry && browser.selection.count === 1 && browser.selection.contains(entry.path)) {
                    root.activate(entry);
                    break;
                }
                root.acceptCurrent();
                break;
            }
        case Qt.Key_A:
            if (!control || !root.multiple)
                return;
            browser.selection.selectAll(browser.directory.entries);
            break;
        case Qt.Key_F:
            if (!control)
                return;
            root.focusSearch();
            break;
        case Qt.Key_L:
            if (!control)
                return;
            browser.editPath();
            break;
        case Qt.Key_H:
            if (!control)
                return;
            root.setShowHidden(!root.showHidden);
            break;
        case Qt.Key_Left:
            if (!alt)
                return;
            browser.back();
            break;
        case Qt.Key_Right:
            if (!alt)
                return;
            browser.forward();
            break;
        case Qt.Key_Up:
            if (!alt)
                return;
            browser.up();
            break;
        case Qt.Key_F2:
            {
                const entry = browser.currentEntry;
                if (!entry || root.capabilities.rename !== true)
                    return;
                browser.beginRename(entry.path);
                break;
            }
        default:
            return;
        }
        event.accepted = true;
    }

    Component.onCompleted: {
        if (autoReset)
            reset();
        Qt.callLater(() => root._motionReady = true);
    }
    Component.onDestruction: {
        _replyToken.stale = true;
        _rememberPath();
    }
    onRejected: _rememberPath()

    Connections {
        target: browser.selection
        enabled: root.saving

        function onPathsChanged() {
            const selected = browser.selectedEntries;
            if (selected.length !== 1 || selected[0].isDir)
                return;
            nameField.text = selected[0].name;
        }
    }

    DWindowHeader {
        id: header

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        visible: root.showHeader
        height: !visible ? 0 : collapsed ? implicitHeight : Math.max(implicitHeight, FileBrowserMetrics.headerHeight)
        bottomPadding: FileBrowserMetrics.pickerCardPadding
        controls: root.windowControls
        title: root.title
        onCloseRequested: root.rejected()
    }

    FileToolbar {
        id: topbar

        anchors.top: header.bottom
        anchors.topMargin: header.height > 0 ? 0 : FileBrowserMetrics.pickerCardPadding
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: FileBrowserMetrics.toolbarInset
        anchors.rightMargin: FileBrowserMetrics.toolbarInset
        backend: root.backend
        showSidebarToggle: !root.compact
        sidebarShown: root.sidebarDocked
        showNewFolder: root.capabilities.mkdir === true
        newFolderEnabled: browser.path !== ""
        allowColumns: false
        showsResults: false
        backEnabled: browser.canGoBack
        forwardEnabled: browser.canGoForward
        upEnabled: browser.canGoUp
        hiddenShown: root.showHidden
        viewMode: root.viewMode
        zoomLevel: root.viewMode === "grid" ? root.gridZoom : root.listZoom
        sortKey: root.sortKey
        sortDescending: root.sortDescending
        currentPath: browser.path
        pathEditing: browser.editingPath
        filterText: browser.nameFilter
        status: browser.directory.total > 0 ? FileFormat.count(browser.directory.total) : ""
        onSidebarToggled: root.setShowSidebar(!root.showSidebar)
        onBackRequested: browser.back()
        onForwardRequested: browser.forward()
        onUpRequested: browser.up()
        onNewFolderRequested: newFolderDialog.show()
        onHiddenToggled: root.setShowHidden(!root.showHidden)
        onViewModeSelected: mode => root.setViewMode(mode)
        onZoomRequested: level => root.setZoom(root.viewMode, level)
        onSortKeySelected: key => root.setSort(key, root.sortDescending)
        onSortDirectionSelected: descending => root.setSort(root.sortKey, descending)
        onFilterChanged: text => browser.nameFilter = text
        onSearchRequested: root._focusFirstMatch()
        onResultsRequested: root._focusFirstMatch()
        onSearchCleared: browser.focusBody()
        onMatchRequested: entry => root.openMatch(entry)
    }

    Item {
        id: sidebarSlot

        anchors.top: topbar.bottom
        anchors.topMargin: FileBrowserMetrics.pickerCardPadding
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        property real openness: root.sidebarDocked ? 1 : 0

        width: sidebarSplitter.sidebarWidth * openness
        clip: true

        Behavior on openness {
            enabled: FileBrowserMetrics.animationsEnabled && root._motionReady

            DAnim {
                id: sidebarSlide

                duration: Style.expressiveDurations.expressiveSlowEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveSlowEffects
            }
        }

        FileBrowserSidebar {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: sidebarSplitter.sidebarWidth
            topInset: 0
            visible: parent.width > 0
            places: root.backend?.userDirs ?? []
            currentPath: browser.path
            onPlaceSelected: target => {
                browser.focusBody();
                browser.navigate(target);
            }
        }
    }

    Item {
        id: content

        anchors.top: sidebarSlot.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: FileBrowserMetrics.contentMargin
        anchors.leftMargin: Math.max(FileBrowserMetrics.contentMargin, sidebarSlot.width)
        anchors.rightMargin: FileBrowserMetrics.contentMargin

        CardSegment {
            id: listSegment

            first: true
            anchors.top: parent.top
            anchors.bottom: actionSegment.top
            anchors.bottomMargin: Style.groupedListGap

            FileBrowserView {
                id: browser

                anchors.fill: parent
                focus: !root.saving
                backend: root.backend
                showSidebar: false
                showNavigation: false
                pathBarHost: topbar.pathSlot
                showHidden: root.showHidden
                filters: root.filters
                sortKey: root.sortKey
                sortDescending: root.sortDescending
                viewMode: root.viewMode
                gridZoom: root.gridZoom
                listZoom: root.listZoom
                listColumns: ["size", "modified"]
                multiSelect: root.multiple
                typeAheadMode: "filter"
                emptyText: nameFilter !== "" ? I18n.tr("No matches") : I18n.tr("This folder is empty", "empty directory placeholder")
                escapeClearsSelection: false
                onPathChanged: {
                    root._error = "";
                    browser.nameFilter = "";
                }
                onActivateRequested: entry => root.activate(entry)
                onFocusRequested: browser.focusBody()
                onFilterRequested: text => topbar.openFilter(text)
                onFilterFocusRequested: topbar.focusFilter()
                onSortRequested: key => root.setSort(key, key === root.sortKey ? !root.sortDescending : false)
                onZoomRequested: (forMode, level) => root.setZoom(forMode, level)
                onRenameRequested: (target, name) => root.renameItem(target, name)
                onItemMenuRequested: (index, pointX, pointY) => {
                    const entry = browser.body.entryAt(index);
                    if (!entry)
                        return;
                    itemMenu.entry = entry;
                    const point = browser.mapToItem(root, pointX, pointY);
                    itemMenu.openAt(point.x, point.y);
                }
                onBackgroundMenuRequested: (pointX, pointY) => {
                    const point = browser.mapToItem(root, pointX, pointY);
                    backgroundMenu.openAt(point.x, point.y);
                }
            }
        }

        CardSegment {
            id: actionSegment

            last: true
            anchors.bottom: parent.bottom
            height: footer.height + FileBrowserMetrics.pickerCardPadding * 2
        }

        Column {
            id: footer

            anchors.bottom: actionSegment.bottom
            anchors.left: actionSegment.left
            anchors.right: actionSegment.right
            anchors.margins: FileBrowserMetrics.pickerCardPadding
            spacing: Style.spacingS

            StyledText {
                width: parent.width
                visible: root._error !== ""
                text: root._error
                color: Style.error
                font.pixelSize: Style.fontSizeSmall
                elide: Text.ElideRight
            }

            Item {
                width: parent.width
                height: FileBrowserMetrics.controlSize

                DTextField {
                    id: nameField

                    anchors.left: parent.left
                    anchors.right: buttons.left
                    anchors.rightMargin: Style.spacingM
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.saving
                    fieldHeight: FileBrowserMetrics.controlSize
                    cornerRadius: Style.fullRadius(width, height)
                    backgroundColor: Style.chipSurface
                    borderWidth: 0
                    focusedBorderWidth: Math.max(Style.outlineWidthFocused, Style.focusRingWidth)
                    placeholderText: I18n.tr("Enter filename...", "file browser save filename input placeholder")
                    isError: text.trim() !== "" && !root.canAccept
                    onAccepted: root.acceptCurrent()
                    Keys.onReturnPressed: event => event.accepted = true
                    Keys.onEnterPressed: event => event.accepted = true
                    Keys.onEscapePressed: event => {
                        event.accepted = true;
                        root.rejected();
                    }
                }

                Row {
                    id: buttons

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.spacingS
                    LayoutMirroring.enabled: I18n.isRtl

                    DButton {
                        text: I18n.tr("Cancel", "file browser overwrite dialog cancel button")
                        variant: "text"
                        onClicked: root.rejected()
                    }

                    DButton {
                        enabled: root.canAccept
                        text: {
                            switch (root.mode) {
                            case "save":
                                return I18n.tr("Save", "file browser save button");
                            case "openFolder":
                                return I18n.tr("Use this folder", "file browser folder selection confirm button");
                            case "openFileOrFolder":
                                return root.selectedFiles.length > 0 ? I18n.tr("Open", "file browser open button") : I18n.tr("Use this folder", "file browser folder selection confirm button");
                            default:
                                return I18n.tr("Open", "file browser open button");
                            }
                        }
                        onClicked: root.acceptCurrent()
                    }
                }
            }
        }
    }

    DSidebarSplitter {
        id: sidebarSplitter

        anchors.top: sidebarSlot.top
        anchors.bottom: sidebarSlot.bottom
        anchors.left: sidebarSlot.right
        anchors.leftMargin: -width / 2
        visible: root.sidebarDocked && !sidebarSlide.running
        cacheKey: "filePicker"
        defaultWidth: FileBrowserMetrics.sidebarWidth
        maximumWidth: root.width / 2
    }

    DMenu {
        id: itemMenu

        property var entry: null

        anchorItem: root

        DMenuItem {
            visible: itemMenu.entry?.isDir === true
            iconName: "folder_open"
            text: I18n.tr("Open", "file browser open button")
            onClicked: {
                itemMenu.close();
                browser.navigate(itemMenu.entry.path);
            }
        }

        DMenuItem {
            visible: root.capabilities.rename === true
            iconName: "edit"
            text: I18n.tr("Rename", "file browser item context menu action")
            onClicked: {
                itemMenu.close();
                browser.beginRename(itemMenu.entry.path);
            }
        }

        DMenuItem {
            visible: root.capabilities.trash === true
            iconName: "delete"
            text: I18n.tr("Move to Trash", "file browser item context menu action")
            onClicked: {
                itemMenu.close();
                const target = itemMenu.entry.path;
                root.trashItems(browser.selection.contains(target) ? browser.selection.paths.slice() : [target]);
            }
        }

        DMenuItem {
            iconName: "content_copy"
            text: I18n.tr("Copy path", "file browser item context menu action")
            onClicked: {
                itemMenu.close();
                Paths.copyPathToClipboard(itemMenu.entry.path);
            }
        }
    }

    DMenu {
        id: backgroundMenu

        anchorItem: root

        DMenuItem {
            visible: root.capabilities.mkdir === true
            iconName: "create_new_folder"
            text: I18n.tr("New folder", "file browser toolbar button creating a folder")
            onClicked: {
                backgroundMenu.close();
                newFolderDialog.show();
            }
        }

        DMenuItem {
            iconName: "content_copy"
            text: I18n.tr("Copy path", "file browser item context menu action")
            onClicked: {
                backgroundMenu.close();
                Paths.copyPathToClipboard(browser.path);
            }
        }
    }

    DDialog {
        id: newFolderDialog

        function show() {
            folderName.text = "";
            opened = true;
            folderName.forceActiveFocus();
        }

        anchors.fill: parent
        embedded: false
        opened: false
        title: I18n.tr("New folder", "file browser toolbar button creating a folder")
        acceptEnabled: FileFormat.validName(folderName.text)
        onAccepted: root.createFolder(folderName.text)
        onRejected: {
            opened = false;
            root._focusStart();
        }

        DTextField {
            id: folderName

            width: parent.width
            outlined: true
            labelText: I18n.tr("Folder name", "label of the name field in the new folder dialog")
        }

        actions: [
            DButton {
                text: I18n.tr("Cancel", "file browser overwrite dialog cancel button")
                variant: "text"
                onClicked: newFolderDialog.rejected()
            },
            DButton {
                enabled: newFolderDialog.acceptEnabled
                text: I18n.tr("Create", "confirm button of the new folder dialog")
                onClicked: newFolderDialog.accepted()
            }
        ]
    }

    DDialog {
        id: overwriteDialog

        anchors.fill: parent
        embedded: false
        opened: root._overwriteTarget !== ""
        title: I18n.tr("File Already Exists", "file browser overwrite dialog title")
        supportingText: I18n.tr("A file with this name already exists. Do you want to overwrite it?", "file browser overwrite dialog message")
        onAccepted: {
            const target = root._overwriteTarget;
            root._overwriteTarget = "";
            root._finish([target]);
        }
        onRejected: {
            root._overwriteTarget = "";
            root._focusStart();
        }
        onOpenedChanged: {
            if (opened)
                forceActiveFocus();
        }

        actions: [
            DButton {
                text: I18n.tr("Cancel", "file browser overwrite dialog cancel button")
                variant: "text"
                onClicked: overwriteDialog.rejected()
            },
            DButton {
                text: I18n.tr("Overwrite", "file browser overwrite dialog confirm button")
                variant: "tonal"
                danger: true
                onClicked: overwriteDialog.accepted()
            }
        ]
    }
}
