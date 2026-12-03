import QtQuick
import qs.DCommon.Common

QtObject {
    id: root

    required property Item target
    property string settingKey: ""

    readonly property var search: settingKey !== "" ? Host.settingsSearch : null
    readonly property Item flickable: search ? ancestor(item => item.hasOwnProperty("contentY") && item.hasOwnProperty("contentItem")) : null
    readonly property bool pageVisible: flickable?.visible ?? false

    function ancestor(matches) {
        for (let item = target.parent; item; item = item.parent) {
            if (matches(item))
                return item;
        }
        return null;
    }

    function sync() {
        if (!search)
            return;
        if (!pageVisible) {
            search.unregisterCard(settingKey, target);
            return;
        }
        search.registerCard(settingKey, target, flickable, ancestor(item => item.collapsible === true && item.expanded !== undefined));
    }

    onPageVisibleChanged: Qt.callLater(sync)

    Component.onDestruction: {
        if (settingKey !== "" && Host.settingsSearch)
            Host.settingsSearch.unregisterCard(settingKey, target);
    }
}
