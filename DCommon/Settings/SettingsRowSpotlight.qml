import QtQuick
import qs.DCommon.Common

// Scrolls a settings row into view and tints it for a moment.
Item {
    id: root

    property Item row: null
    property bool keyboard: false

    function show(row, keyboard) {
        hold.stop();
        root.row = row;
        root.keyboard = keyboard;
        settle.restart();
    }

    function pageOf(row) {
        for (let item = row?.parent; item; item = item.parent) {
            if (item.isSettingsPage === true)
                return item;
        }
        return null;
    }

    function focusInside(container) {
        const target = container.clickable ? container : container.nextItemInFocusChain(true);
        for (let item = target; item; item = item.parent) {
            if (item !== container)
                continue;
            target.forceActiveFocus(Qt.TabFocusReason);
            return;
        }
    }

    Binding {
        target: root.row
        property: "highlighted"
        value: true
        when: hold.running && root.row !== null
    }

    // A page picked this frame lays its rows out on the next one
    Timer {
        id: settle

        interval: 0
        onTriggered: {
            const page = root.pageOf(root.row);
            if (!page)
                return;
            page.revealRow(root.row);
            hold.restart();
            if (root.keyboard)
                root.focusInside(root.row);
        }
    }

    Timer {
        id: hold

        interval: Timing.holdShort
        onTriggered: root.row = null
    }
}
