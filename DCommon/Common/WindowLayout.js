.pragma library

// How an app window draws its own chrome: window buttons in the top row, a drag handle, or nothing.
var values = ["integrated", "handle", "hidden"];

function normalize(value) {
    return values.indexOf(value) >= 0 ? value : "integrated";
}

function fromTitleBar(titleBar) {
    return titleBar ? "integrated" : "handle";
}

// Compositor title bars replace any chrome of our own.
function effective(layout, ownDecorations) {
    return ownDecorations ? normalize(layout) : "integrated";
}
