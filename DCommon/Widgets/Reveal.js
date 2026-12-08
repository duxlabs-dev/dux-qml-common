.pragma library

// contentY that keeps [top, bottom] (content coordinates) in view and clear of the top fade, top edge winning
function contentYFor(view, top, bottom, insetTop) {
    const minY = view.originY;
    const maxY = Math.max(minY, minY + view.contentHeight - view.height);
    let y = view.contentY;
    if (bottom > y + view.height)
        y = bottom - view.height;
    if (top < y + insetTop)
        y = top - insetTop;
    return Math.max(minY, Math.min(maxY, y));
}
