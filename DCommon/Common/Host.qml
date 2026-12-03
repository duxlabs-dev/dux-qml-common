pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    property var session: null
    property var cache: null
    property var files: null
    // lookup(path) returns {color, emblem, icon} or null
    property var appearance: null
    // highlightSection, targetSection, registeredCards, registerCard(key, item, flickable, section), unregisterCard(key, item)
    property var settingsSearch: null
    property bool hyprlandFocusGrab: false
    property bool ownWindowDecorations: true
}
