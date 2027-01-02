pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

DFilterChip {
    id: root

    property string label: ""
    property var options: []
    property int currentIndex: 0

    signal selectionChanged(int index)

    function openMenu() {
        const menu = menuComponent.createObject(root);
        menu.openAt(I18n.isRtl ? width - menu.width : 0, height + Style.spacingXS);
    }

    text: selected ? label + ": " + options[currentIndex] : label
    selected: currentIndex !== 0
    showCheck: false
    trailingIconName: "arrow_drop_down"
    Accessible.role: Accessible.ButtonMenu
    Accessible.name: label + ": " + (options[currentIndex] ?? "")
    onClicked: openMenu()

    Component {
        id: menuComponent

        DMenu {
            id: menu

            onClosed: destroy()

            Repeater {
                model: root.options

                DMenuItem {
                    required property string modelData
                    required property int index

                    text: modelData
                    checkable: true
                    checked: index === root.currentIndex
                    onClicked: {
                        root.currentIndex = index;
                        root.selectionChanged(index);
                        menu.close();
                    }
                }
            }
        }
    }
}
