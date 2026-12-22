pragma ComponentBehavior: Bound

import QtQuick
import "SettingsSearch.js" as SettingsSearch

// Shows one settings page and searches the rows of all of them. The other pages only exist while a query is set.
Item {
    id: root

    // [{id, component, title, hint, icon, accent}]
    property var pages: []
    property var currentPage: null
    property string query: ""
    property var results: []

    readonly property bool searching: query.trim() !== ""
    readonly property Item currentItem: loaders.count > 0 ? loaders.itemAt(pages.findIndex(page => page.id === currentPage))?.item ?? null : null

    function refreshResults() {
        rebuild.restart();
    }

    // Call once currentPage is the result's page
    function showResult(result, keyboard) {
        if (result.row) {
            spotlight.show(result.row, keyboard);
            return;
        }
        if (keyboard && currentItem)
            spotlight.focusInside(currentItem);
    }

    function searchEntries() {
        const entries = [];
        for (let index = 0; index < loaders.count; index++) {
            const item = loaders.itemAt(index)?.item;
            if (!item)
                continue;
            for (const hit of SettingsSearch.collectRows(item))
                entries.push({
                    "page": pages[index].id,
                    "title": hit.row.title,
                    "subtitle": hit.row.subtitle,
                    "keywords": hit.row.keywords,
                    "section": hit.section,
                    "row": hit.row
                });
        }
        return entries;
    }

    clip: searching
    onQueryChanged: refreshResults()

    Timer {
        id: rebuild

        interval: 0
        onTriggered: root.results = root.searching ? SettingsSearch.results(root.query, root.pages, root.searchEntries()) : []
    }

    SettingsRowSpotlight {
        id: spotlight
    }

    Repeater {
        id: loaders

        model: root.pages.length

        Loader {
            required property int index
            readonly property bool current: root.currentPage === root.pages[index].id

            width: root.width
            height: root.height
            // Rows of a hidden page read as invisible, so the pages being searched wait below the clip
            y: current ? 0 : root.height
            active: current || root.searching
            enabled: current
            sourceComponent: root.pages[index].component
            onLoaded: root.refreshResults()
        }
    }
}
