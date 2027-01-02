import QtQuick
import qs.DCommon.Common

Flow {
    id: root

    property var model: []
    property int currentIndex: 0
    property bool multiSelect: false
    property var selectedValues: []
    property int chipHeight: Style.buttonHeightXS
    property int chipPadding: Style.spacingL
    property real chipRadius: Style.cornerRadiusM
    property bool showCheck: true
    property bool showCounts: true
    property int chipFocusPolicy: -1
    readonly property int focusIndex: Math.max(0, Math.min(currentIndex, (model?.length ?? 0) - 1))

    readonly property real singleRowWidth: {
        let total = spacing * Math.max(0, chipRepeater.count - 1);
        for (let i = 0; i < chipRepeater.count; i++)
            total += chipRepeater.itemAt(i)?.width ?? 0;
        return total;
    }

    signal selectionChanged(int index)
    signal selectionToggled(int index, bool selected)

    spacing: Style.spacingS
    width: parent ? parent.width : Style.smallBreakpoint
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    function requestFocus(backwards) {
        chipRepeater.itemAt(focusIndex)?.forceActiveFocus(backwards ? Qt.BacktabFocusReason : Qt.TabFocusReason);
    }

    Keys.onPressed: event => {
        const count = model?.length ?? 0;
        if (!enabled || count === 0 || multiSelect)
            return;
        const forwardKey = I18n.isRtl ? Qt.Key_Left : Qt.Key_Right;
        const backwardKey = I18n.isRtl ? Qt.Key_Right : Qt.Key_Left;
        const step = event.key === forwardKey ? 1 : event.key === backwardKey ? -1 : 0;
        if (step === 0)
            return;
        let next = currentIndex;
        do
            next = (next + step + count) % count;
        while (next !== currentIndex && !chipRepeater.itemAt(next)?.enabled)
        if (next === currentIndex)
            return;
        currentIndex = next;
        selectionChanged(next);
        chipRepeater.itemAt(next)?.forceActiveFocus(Qt.TabFocusReason);
        event.accepted = true;
    }

    Repeater {
        id: chipRepeater
        model: root.model

        DFilterChip {
            id: chip
            required property var modelData
            required property int index

            readonly property bool detailed: typeof modelData === "object"
            readonly property string label: detailed ? (modelData.label || "") : modelData
            readonly property bool opensMenu: detailed && modelData.opensMenu === true
            readonly property int count: detailed ? (modelData.count || 0) : 0
            property var value: detailed && modelData.value !== undefined ? modelData.value : label

            text: label + (root.showCounts && count > 0 ? " (" + count + ")" : "")
            iconName: detailed ? (modelData.icon || "") : ""
            tooltip: detailed ? (modelData.tooltip || "") : ""
            selected: root.multiSelect ? root.selectedValues.includes(value) : index === root.currentIndex
            showCheck: root.showCheck
            chipPadding: root.chipPadding
            chipRadius: root.chipRadius
            height: root.chipHeight
            enabled: !detailed || modelData.enabled !== false
            focusPolicy: {
                if (root.chipFocusPolicy >= 0)
                    return root.chipFocusPolicy;
                return activeFocus || root.multiSelect || index === root.focusIndex ? Qt.StrongFocus : Qt.ClickFocus;
            }
            Accessible.role: {
                if (opensMenu)
                    return Accessible.ButtonMenu;
                return root.multiSelect ? Accessible.CheckBox : Accessible.RadioButton;
            }
            checkable: !opensMenu
            checked: selected
            onClicked: {
                if (root.multiSelect) {
                    root.selectionToggled(index, !selected);
                    return;
                }
                root.currentIndex = index;
                root.selectionChanged(index);
            }
        }
    }
}
