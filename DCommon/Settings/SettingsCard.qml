pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

Column {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    readonly property bool isSettingsCard: true

    property string tab: ""
    property var tags: []
    property string settingKey: ""

    property string title: ""
    property string description: ""
    // Not drawn; an app's search index reads it for the result icon
    property string iconName: ""
    property bool collapsible: false
    property bool expanded: true
    property real headerLeftPadding: 0

    default property alias content: contentGroup.content
    property alias headerActions: sectionLabel.actions
    property alias slotColor: contentGroup.slotColor

    readonly property bool isHighlighted: settingKey !== "" && Host.settingsSearch?.highlightSection === settingKey
    readonly property bool collapsed: collapsible && !expanded
    // Rows of a card that starts collapsed can wait until it opens or a search looks for one of them
    property bool opened: false
    readonly property bool searchPending: collapsed && (Host.settingsSearch?.targetSection ?? "") !== "" && Host.settingsSearch.registeredCards[Host.settingsSearch.targetSection] === undefined
    readonly property bool contentWanted: !collapsed || opened || searchPending

    onContentWantedChanged: {
        if (contentWanted)
            opened = true;
    }
    readonly property bool hasHeader: root.title !== "" || root.description !== ""
    readonly property bool leadsPage: {
        for (let item = root; item?.parent; item = item.parent) {
            if (item.parent.isSettingsPageColumn === true)
                return item.y <= item.parent.topPadding;
            if (item.y > 0)
                return false;
        }
        return false;
    }
    property bool userToggledCollapse: false

    width: parent?.width ?? 0
    spacing: 0

    SettingsSearchRegistration {
        target: root
        settingKey: root.settingKey
    }

    SettingsSectionLabel {
        id: sectionLabel
        width: parent.width
        text: root.title
        description: root.description
        topGap: root.leadsPage ? 0 : SettingsMetrics.sectionLabelTopGap
        visible: root.hasHeader
        collapsible: root.collapsible
        expanded: root.expanded
        onToggleRequested: {
            root.userToggledCollapse = true;
            root.expanded = !root.expanded;
        }
    }

    Item {
        id: collapseWrapper
        visible: !root.collapsed || height > 0
        enabled: !root.collapsed
        width: parent.width
        height: root.collapsed ? 0 : contentGroup.implicitHeight
        clip: root.collapsible

        Behavior on height {
            enabled: root.userToggledCollapse
            NumberAnimation {
                duration: SettingsMetrics.expandDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                onRunningChanged: {
                    if (!running)
                        root.userToggledCollapse = false;
                }
            }
        }

        SettingsGroup {
            id: contentGroup
            width: parent.width
            highlighted: root.isHighlighted
        }
    }
}
