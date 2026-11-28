.pragma library
.import Quickshell as QS

var screenInset = 96;
var minimumScreenInset = 192;

// A placeholder screen (no outputs left) is 0x0; a size derived from it is a zero geometry and the compositor drops the connection.
function bounded(value, screenExtent, inset) {
    const available = screenExtent - (inset ?? screenInset);
    return available > 0 ? Math.min(value, available) : value;
}

function extent(preferred, floor, parentExtent, screenExtent, inset) {
    const withinParent = parentExtent > 0 ? Math.min(preferred, parentExtent) : preferred;
    return Math.round(Math.max(bounded(withinParent, screenExtent, inset), floor));
}

// A window reports the primary screen until it is mapped; openingScreen names where one without a parent will appear.
function openingExtent(window, axis, openingScreen) {
    const screen = window.parentWindow?.screen ?? openingScreen ?? window.screen;
    return screen?.[axis] ?? 0;
}

function smallestExtent(window, axis) {
    const parent = window.parentWindow ?? null;
    if (parent)
        return parent.screen?.[axis] ?? 0;
    let smallest = window.screen?.[axis] ?? 0;
    const screens = QS.Quickshell.screens;
    for (let i = 0; i < screens.length; i++) {
        const size = screens[i][axis];
        if (size > 0 && (smallest <= 0 || size < smallest))
            smallest = size;
    }
    return smallest;
}

function width(window, preferred, openingScreen) {
    return extent(preferred, window.minimumSize.width, window.parentWindow?.width ?? 0, openingExtent(window, "width", openingScreen));
}

function height(window, preferred, openingScreen) {
    return extent(preferred, window.minimumSize.height, window.parentWindow?.height ?? 0, openingExtent(window, "height", openingScreen));
}

function minimumSize(window, width, height) {
    return Qt.size(Math.round(bounded(width, smallestExtent(window, "width"), minimumScreenInset)), Math.round(bounded(height, smallestExtent(window, "height"), minimumScreenInset)));
}
