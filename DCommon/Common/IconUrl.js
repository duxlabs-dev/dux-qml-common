.pragma library

// A new "rev" query makes Qt Quick reload the icon; the provider must ignore it.
function withRevision(url, revision) {
    if (!url)
        return "";
    if (!url.startsWith("image://icon/"))
        return url;
    const query = url.indexOf("?");
    if (query === -1)
        return url + "?rev=" + revision;
    // A bare "?" is part of the icon name to the provider.
    if (url.indexOf("=", query) === -1)
        return url;
    return url + "&rev=" + revision;
}

// Qt Quick multiplies sourceSize by the pixel ratio only for these sources
// (QQuickPixmap::isScalableImageFormat); a PNG or a data: SVG decodes at sourceSize as given.
function scalesWithWindow(url) {
    const text = String(url || "");
    if (text.startsWith("image:"))
        return true;
    if (text.startsWith("data:"))
        return false;
    const path = text.replace(/[?#].*$/, "");
    return path.endsWith("svg") || path.endsWith("svgz") || path.endsWith("pdf");
}

// Steps of 4 keep a raster within a few pixels of the size it is drawn at, and bound how often
// a size animation reloads it.
function stepSize(size) {
    return Math.max(16, Math.ceil(size / 4) * 4);
}

function loadSize(url, size, pixelRatio) {
    return scalesWithWindow(url) ? size : size * Math.max(1, pixelRatio || 1);
}

// Bytes a pooled image holds while off-window.
function shelfBytes(url, size, appPixelRatio) {
    const pixels = Math.ceil(scalesWithWindow(url) ? size * Math.max(1, appPixelRatio || 1) : size);
    return pixels * pixels * 4;
}

// An app icon value: "material:<name>", "unicode:<text>", "svg:<source>",
// "svg+corner:<source>|<corner>", "image:<path or URL>", or a theme name, path or URL.
function parseIconValue(value) {
    const text = String(value || "");
    if (text.startsWith("material:"))
        return { kind: "material", name: text.substring(9) };
    if (text.startsWith("unicode:"))
        return { kind: "unicode", text: text.substring(8) };
    if (text.startsWith("svg+corner:")) {
        const parts = text.substring(11).split("|");
        return { kind: "svg", source: parts[0] || "", corner: parts[1] || "" };
    }
    if (text.startsWith("svg:"))
        return { kind: "svg", source: text.substring(4), corner: "" };
    if (text.startsWith("image:") && !text.startsWith("image://"))
        return { kind: "image", source: text.substring(6) };
    return { kind: text ? "name" : "", name: text };
}

// Values only a renderer can draw; the rest name an image.
function needsRenderer(value) {
    const kind = parseIconValue(value).kind;
    return kind === "material" || kind === "unicode" || kind === "svg";
}

// A local file, as a path or file: URL; any other URL (image://, qrc:, data:, http:) is not one.
function isFilePath(path) {
    const text = String(path || "");
    return text.startsWith("file:") || !/^[a-z][a-z0-9+.-]*:/i.test(text);
}
