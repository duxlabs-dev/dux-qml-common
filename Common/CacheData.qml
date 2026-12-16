pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    property var fileBrowserSettings: ({})
    property var sidebarWidths: ({})

    function saveCache() {
    }
}
