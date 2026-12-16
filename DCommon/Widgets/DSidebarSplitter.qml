pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

DSplitter {
    id: root

    property string cacheKey: ""
    property real defaultWidth: Style.sidebarWidth
    property real minimumWidth: Math.round(defaultWidth * 0.75)
    property real maximumWidth: Infinity
    property real chosenWidth: -1
    property real startWidth: 0
    property real startChosen: -1
    property bool reverting: false
    readonly property real storedWidth: cacheKey !== "" ? (Host.cache?.sidebarWidths?.[cacheKey] ?? -1) : -1
    readonly property real preferredWidth: chosenWidth > 0 ? chosenWidth : storedWidth > 0 ? storedWidth : defaultWidth
    readonly property real sidebarWidth: clamp(preferredWidth)

    function clamp(width) {
        return Math.round(Math.max(minimumWidth, Math.min(maximumWidth, width)));
    }

    function store(width) {
        const cache = Host.cache;
        if (cacheKey === "" || !cache || cache.sidebarWidths === undefined) {
            chosenWidth = width;
            return;
        }
        const all = Object.assign({}, cache.sidebarWidths);
        if (width > 0)
            all[cacheKey] = width;
        else
            delete all[cacheKey];
        cache.sidebarWidths = all;
        cache.saveCache();
        chosenWidth = -1;
    }

    lineColor: "transparent"
    stateColor: "transparent"
    activeFocusOnTab: false
    onStarted: {
        startWidth = sidebarWidth;
        startChosen = chosenWidth;
    }
    onMoved: offset => chosenWidth = clamp(startWidth + offset)
    onCanceled: reverting = true
    onFinished: {
        if (reverting) {
            reverting = false;
            chosenWidth = startChosen;
            return;
        }
        store(chosenWidth);
    }
    onStepped: delta => store(clamp(sidebarWidth + delta))
    onReset: store(-1)
}
