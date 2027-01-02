import QtQuick

// A row that is one SettingsField, or several side by side
SettingsRow {
    id: root

    default property alias fields: cells.data

    readonly property bool split: !SettingsMetrics.continuousGroups && cells.visibleChildren.length > 1
    readonly property bool transparentSlot: split

    paintBackground: !split && !(parent?.isSettingsGroupHost ?? false)
    paddingH: 0
    paddingV: 0

    onSplitChanged: groupHost?.parent.queueLayout()

    body: Row {
        id: cells

        readonly property Item row: root
        readonly property real cellHeight: Array.from(visibleChildren).reduce((tallest, cell) => Math.max(tallest, cell.implicitHeight), 0)
        readonly property real labelScale: Array.from(visibleChildren).reduce((smallest, cell) => Math.min(smallest, cell.labelFitScale ?? 1), 1)

        width: parent.width
        spacing: root.split ? SettingsMetrics.groupGap : 0
    }
}
