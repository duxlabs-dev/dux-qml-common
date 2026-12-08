.pragma library

function foregroundAlpha(enabled, opacity) {
    if (!enabled)
        return 0;
    if (typeof opacity !== "number" || !isFinite(opacity))
        return 1;
    return Math.max(0, Math.min(1, opacity));
}

function isFloatingWindow(item) {
    for (let current = item; current; current = current.parent) {
        if (typeof current.isFloatingWindowSurface === "boolean")
            return current.isFloatingWindowSurface;
        if (current.disablePopupTransparency === true)
            return true;
    }
    return false;
}

// A surface role setting as DMS stores it; "default" and an empty "custom" keep the fallback
function roleColor(palette, mode, customColor, fallback) {
    switch (mode) {
    case "s":
        return palette.surface;
    case "sc":
        return palette.surfaceContainer;
    case "sch":
        return palette.surfaceContainerHigh;
    case "schh":
        return palette.surfaceContainerHighest;
    case "inverseSurface":
        return palette.inverseSurface;
    case "primaryContainer":
        return palette.primaryContainer;
    case "secondaryContainer":
        return palette.secondaryContainer;
    case "tertiaryContainer":
        return palette.tertiaryContainer;
    case "custom":
        return customColor || fallback;
    default:
        return fallback;
    }
}
