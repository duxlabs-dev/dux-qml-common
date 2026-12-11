import QtQuick

Column {
    id: root

    property real edgeRadius: 0
    property Item firstRow: null
    property Item lastRow: null

    function visibleRows() {
        const found = [];
        collectRows(root, found);
        return found;
    }

    function collectRows(item, out) {
        for (const child of item.children) {
            if (!child.visible)
                continue;
            if (child instanceof FileMenuItem) {
                out.push(child);
                continue;
            }
            collectRows(child, out);
        }
    }

    // Rows call this when something changes.
    // To avoid going over all rows often when for example all of them become visible
    // when the menu opens, this batches these updates.
    function scheduleEdges() {
        Qt.callLater(updateEdges);
    }

    function updateEdges() {
        if (!visible)
            return;
        const rows = visibleRows();
        firstRow = rows[0] ?? null;
        lastRow = rows[rows.length - 1] ?? null;
    }

    spacing: 0

    onChildrenChanged: scheduleEdges()
    // The queued pass would land after the first frame, so showing updates at once.
    onVisibleChanged: {
        if (visible)
            updateEdges();
    }
}
