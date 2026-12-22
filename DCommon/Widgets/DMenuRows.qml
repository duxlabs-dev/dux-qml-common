import QtQuick

Column {
    id: root

    enum Edge {
        Inner,
        Section,
        Outer
    }

    property real outerRadius: 0
    property real sectionRadius: innerRadius
    property real innerRadius: 0
    // in segmented style, every section becomes its own card with. `DMenuDivider`s are spacing instead of a visible line
    property bool segmented: false
    // padding of a card and its rows
    property real inset: 0
    // Section spans in this column's coordinates, before insets: [{ top, bottom }]
    property var sections: []
    property real rowsWidth: 0

    function radiusFor(edge) {
        switch (edge) {
        case DMenuRows.Outer:
            return outerRadius;
        case DMenuRows.Section:
            return sectionRadius;
        default:
            return innerRadius;
        }
    }

    function visibleRows() {
        const found = [];
        collect(root, found, false);
        return found;
    }

    function collect(item, out, withSeparators) {
        for (const child of item.children) {
            if (!child.visible)
                continue;
            if (child instanceof DMenuRows)
                continue;
            if (child instanceof DMenuItem) {
                out.push(child);
                continue;
            }
            if (child instanceof DMenuDivider) {
                if (withSeparators)
                    out.push(child);
                continue;
            }
            collect(child, out, withSeparators);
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
        const entries = [];
        collect(root, entries, true);
        rowsWidth = entries.reduce((widest, entry) => entry instanceof DMenuItem ? Math.max(widest, entry.implicitWidth) : widest, 0);

        // leading, trailing and repeated separators are dropped
        const groups = [];
        const separators = [];
        let rows = [];
        // holds a separator until it is confirmed. It gets confirmed by a row that follows
        // separators that follow while one is still pending are collapsed
        let pendingSeparator = null;
        for (const entry of entries) {
            if (entry instanceof DMenuItem) {
                if (pendingSeparator) {
                    separators.push(pendingSeparator);
                    groups.push(rows);
                    rows = [];
                    pendingSeparator = null;
                }
                rows.push(entry);
                continue;
            }
            entry.collapsed = rows.length === 0 || pendingSeparator !== null;
            if (!entry.collapsed)
                pendingSeparator = entry;
        }
        if (pendingSeparator)
            pendingSeparator.collapsed = true;
        if (rows.length > 0)
            groups.push(rows);

        groups.forEach((group, index) => {
            const first = index === 0;
            const last = index === groups.length - 1;
            group.forEach((row, at) => {
                row.topEdge = at > 0 ? DMenuRows.Inner : first ? DMenuRows.Outer : DMenuRows.Section;
                row.bottomEdge = at < group.length - 1 ? DMenuRows.Inner : last ? DMenuRows.Outer : DMenuRows.Section;
            });
        });

        if (!segmented) {
            if (sections.length > 0)
                sections = [];
            return;
        }
        // Collapsing separators moves rows, so lay out before measuring
        forceLayout();
        const spans = [];
        let top = 0;
        for (const separator of separators) {
            const edge = separator.mapToItem(root, 0, 0).y;
            spans.push({
                "top": top,
                "bottom": edge
            });
            top = edge + separator.height;
        }
        if (groups.length > 0)
            spans.push({
                "top": top,
                "bottom": height
            });
        if (!sameSpans(spans))
            sections = spans;
    }

    function sameSpans(spans) {
        if (spans.length !== sections.length)
            return false;
        return spans.every((span, index) => span.top === sections[index].top && span.bottom === sections[index].bottom);
    }

    spacing: 0

    onChildrenChanged: scheduleEdges()
    onSegmentedChanged: scheduleEdges()
    // Rows can move without any of them changing visibility, e.g. when one gets taller
    onHeightChanged: scheduleEdges()
    // The queued pass would land after the first frame, so showing updates at once
    onVisibleChanged: {
        if (visible)
            updateEdges();
    }
}
