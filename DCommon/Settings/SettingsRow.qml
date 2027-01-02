pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.DCommon.Common
import qs.DCommon.Widgets

T.Control {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    readonly property bool isSettingsRow: true
    property Item groupItem: root

    property string tab: ""
    property var tags: []
    property string keywords: ""
    property string settingKey: ""

    property string title: ""
    property bool singleLineTitle: false
    property string subtitle: ""
    property color subtitleColor: supportingContentColor
    property string iconName: ""
    property bool iconBox: false
    property bool clickable: false
    // True while a nested control of a clickable row is hovered or focused: the row stays at rest.
    property bool nestedControlActive: false
    property bool showChevron: false
    property string trailingBadge: ""
    property bool trailingOnTitleLine: false
    property color trailingBadgeColor: supportingContentColor
    readonly property bool insideRow: (parent?.isSettingsRowBody ?? false) || (parent?.parent?.isSettingsRowBody ?? false)
    property bool paintBackground: !insideRow && !(parent?.isSettingsGroupHost ?? false)
    property real paddingH: insideRow ? 0 : SettingsMetrics.rowPaddingH
    property real paddingV: SettingsMetrics.rowPaddingV
    readonly property Item groupHost: groupItem.parent?.isSettingsGroupHost ? groupItem.parent : groupItem.parent?.parent?.isSettingsGroupHost ? groupItem.parent.parent : null
    readonly property color slotColor: groupHost?.slotColor ?? SettingsMetrics.rowColor
    property color rowColor: slotColor
    property bool active: false
    property color selectedRowColor: Style.selectedContainer
    property color selectedContentColor: Style.onSelectedContainer
    readonly property color contentColor: active ? selectedContentColor : Style.surfaceText
    readonly property color supportingContentColor: active ? selectedContentColor : Style.surfaceVariantText
    property color iconColor: active ? Style.accentOnSelectedContainer : Style.primary
    property color titleColor: contentColor

    property var resetStore: Style.settings
    property var resetKeys: settingKey !== "" && resetStore === Style.settings && resetStore?.hasSetting?.(settingKey) === true ? [settingKey] : []
    property bool modified: resetKeys.length > 0 && resetStore?.isDefault(resetKeys) === false
    property bool resetByKeys: true
    property bool resetInHeader: true
    property string resetIconName: "restart_alt"
    property string resetText: I18n.tr("Reset to default")

    default property alias trailing: trailingSlot.data
    property alias leading: leadingSlot.data
    property alias body: bodySlot.data
    property alias supporting: supportingSlot.data

    readonly property bool hasBody: bodySlot.height > 0
    readonly property bool hasText: title !== "" || subtitle !== ""
    readonly property bool isHighlighted: settingKey !== "" && Host.settingsSearch?.highlightSection === settingKey
    property bool highlighted: isHighlighted
    property bool inGroup: groupHost !== null
    readonly property bool isFirstInGroup: _edge(true)
    readonly property bool isLastInGroup: _edge(false)
    property bool dividerBefore: inGroup && !isFirstInGroup
    property real topRadius: isFirstInGroup ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
    property real bottomRadius: isLastInGroup ? Style.groupedListOuterRadius : SettingsMetrics.groupInnerRadius
    property real topLeftRadius: topRadius
    property real topRightRadius: topRadius
    property real bottomLeftRadius: bottomRadius
    property real bottomRightRadius: bottomRadius
    property real minHeight: title !== "" && subtitle !== "" ? SettingsMetrics.rowMinHeightTwoLine : SettingsMetrics.rowMinHeight
    // Keyboard focus on the row or any control inside it tints the row, so navigation reads without a focus ring
    readonly property Item activeItem: Window.activeFocusItem
    readonly property bool focusWithin: (activeItem?.visualFocus ?? false) && _contains(activeItem)
    readonly property real leadingExtent: leadingArea.visible ? leadingArea.width + Style.spacingL : 0
    readonly property real titleNeed: titleText.visible ? titleText.implicitWidth + (titleText.resettable ? titleText.chipTrailing : 0) : 0
    readonly property real textRoom: headerLine.width - leadingExtent - SettingsMetrics.rowContentSpacing - trailingArea.width
    readonly property bool trailingFolded: hasText && trailingArea.visible && trailingArea.width > 0 && textRoom < Math.min(SettingsMetrics.rowTextMinWidth, titleNeed)
    readonly property real headerBand: paddingV * 2 + headerLine.height
    readonly property real bodyGap: clickable ? paddingV : Style.spacingM
    readonly property bool headerHovered: rowHover.hovered && (!hasBody || rowHover.point.position.y < headerBand)
    readonly property bool resetChipHovered: resetChipLoader.item?.hovered ?? false

    function _contains(item) {
        for (let p = item; p; p = p.parent) {
            if (p === root)
                return true;
        }
        return false;
    }

    signal clicked(bool keyboard)
    signal resetRequested

    onResetRequested: {
        if (resetByKeys)
            resetStore.resetToDefault(resetKeys);
    }

    focusPolicy: clickable ? Qt.StrongFocus : Qt.NoFocus
    Accessible.role: clickable ? Accessible.Button : Accessible.NoRole
    Accessible.name: title
    Accessible.description: subtitle
    Accessible.onPressAction: {
        if (clickable && enabled)
            clicked(true);
    }

    Keys.onPressed: event => {
        if (!clickable || !enabled)
            return;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.clicked(true);
            event.accepted = true;
            break;
        }
    }

    function _edge(first) {
        if (!groupHost)
            return true;
        const container = groupItem.parent;
        if (container === groupHost)
            return groupHost.isEdge(groupItem, first);
        return groupHost.isEdge(container, first) && _edgeInContainer(first);
    }

    function _edgeInContainer(first) {
        const siblings = groupItem.parent?.visibleChildren;
        if (!siblings)
            return true;
        let seen = null;
        for (let i = 0; i < siblings.length; i++) {
            const c = siblings[i];
            if (c.isSettingsRow !== true)
                continue;
            if (first)
                return c === groupItem;
            seen = c;
        }
        return seen === groupItem;
    }

    width: parent?.width ?? 0
    height: implicitHeight
    implicitHeight: paddingV * 2 + headerLine.height + (hasBody ? bodySlot.height + (headerLine.height > 0 ? bodyGap : 0) : 0)

    SettingsSearchRegistration {
        target: root
        settingKey: root.settingKey
    }

    Rectangle {
        anchors.fill: parent
        visible: root.paintBackground || root.active || root.highlighted
        color: {
            if (root.active)
                return root.selectedRowColor;
            if (!root.paintBackground)
                return SettingsMetrics.rowHighlightColor;
            return root.highlighted ? Style.blend(root.rowColor, Style.primary, SettingsMetrics.highlightBlend) : root.rowColor;
        }
        border.width: {
            if (!root.paintBackground)
                return 0;
            return root.inGroup ? SettingsMetrics.groupEdgeWidth : Style.layerOutlineWidth;
        }
        border.color: Style.outlineMedium
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius

        Loader {
            x: SettingsMetrics.rowPaddingH
            width: parent.width - SettingsMetrics.rowPaddingH * 2
            active: root.paintBackground && SettingsMetrics.continuousGroups && root.dividerBefore
            sourceComponent: Rectangle {
                height: Style.dividerWidth
                color: SettingsMetrics.groupDividerColor
            }
        }
    }

    // Most rows are never pressed or focused, so the state layer, ripple, click target and focus ring wait for one that is
    Loader {
        anchors.fill: parent
        active: root.clickable || root.focusWithin

        sourceComponent: Item {
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: root.hasBody && !root.focusWithin ? root.headerBand : root.height
                color: root.contentColor
                opacity: {
                    if (!root.enabled)
                        return 0;
                    if (clickControl.down)
                        return Style.stateLayerPressed;
                    if (root.nestedControlActive)
                        return root.visualFocus ? Style.stateLayerFocus : 0;
                    if (root.focusWithin)
                        return Style.stateLayerFocus;
                    return root.headerHovered && !root.resetChipHovered ? Style.stateLayerHover : 0;
                }
                topLeftRadius: root.topLeftRadius
                topRightRadius: root.topRightRadius
                bottomLeftRadius: height < root.height ? 0 : root.bottomLeftRadius
                bottomRightRadius: height < root.height ? 0 : root.bottomRightRadius

                Behavior on opacity {
                    NumberAnimation {
                        duration: SettingsMetrics.fadeDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                    }
                }
            }

            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: root.hasBody ? root.headerBand : root.height

                DRipple {
                    id: ripple
                    visible: root.clickable
                    rippleColor: root.contentColor
                    topLeftRadius: root.topLeftRadius
                    topRightRadius: root.topRightRadius
                    bottomLeftRadius: root.hasBody ? 0 : root.bottomLeftRadius
                    bottomRightRadius: root.hasBody ? 0 : root.bottomRightRadius
                }

                StyledButton {
                    id: clickControl
                    anchors.fill: parent
                    enabled: root.clickable && root.enabled
                    hoverEnabled: false
                    focusPolicy: Qt.NoFocus
                    background: null
                    Accessible.ignored: true
                    onPressedChanged: {
                        if (pressed) {
                            root.forceActiveFocus(Qt.MouseFocusReason);
                            ripple.trigger(pressX, pressY);
                        }
                    }
                    onClicked: root.clicked(false)
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: Style.focusRingWidth / 2
                topLeftRadius: Math.max(0, root.topLeftRadius - Style.focusRingWidth / 2)
                topRightRadius: Math.max(0, root.topRightRadius - Style.focusRingWidth / 2)
                bottomLeftRadius: Math.max(0, root.bottomLeftRadius - Style.focusRingWidth / 2)
                bottomRightRadius: Math.max(0, root.bottomRightRadius - Style.focusRingWidth / 2)
                color: "transparent"
                border.width: Style.focusRingWidth
                border.color: Style.focusRingColor
                visible: root.visualFocus && root.clickable
            }
        }
    }

    // Hover must live on the row itself: Qt skips siblings once a hover-enabled child is hovered
    HoverHandler {
        id: rowHover
        enabled: root.clickable
        cursorShape: root.headerHovered && !root.nestedControlActive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Column {
        id: mainColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.paddingH
        anchors.rightMargin: root.paddingH
        spacing: root.bodyGap

        Item {
            id: headerLine

            readonly property real textBand: Math.max(textColumn.implicitHeight, leadingArea.visible ? leadingArea.implicitHeight : 0)
            readonly property real bandHeight: root.trailingFolded ? textBand : height

            visible: height > 0
            width: parent.width
            implicitHeight: root.trailingFolded ? textBand + root.bodyGap + trailingArea.implicitHeight : Math.max(textBand, trailingArea.implicitHeight)
            height: Math.max(implicitHeight, (root.hasText || trailingSlot.children.length > 0 ? root.minHeight : 0) - root.paddingV * 2)

            Row {
                id: leadingArea
                anchors.left: parent.left
                y: (parent.bandHeight - height) / 2
                spacing: Style.spacingL
                visible: leadingSlot.children.length > 0 || root.iconName !== ""
                opacity: root.enabled ? 1 : SettingsMetrics.disabledOpacity

                Row {
                    id: leadingSlot
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.spacingS
                    visible: children.length > 0
                }

                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    active: root.iconName !== ""
                    // Sized here: a Loader keeps its last item's width after unloading.
                    width: active ? (root.iconBox ? SettingsMetrics.heroLeadingSize : Style.iconSize) : 0
                    height: width

                    sourceComponent: Rectangle {
                        radius: Style.fullRadius(width, height)
                        color: root.iconBox ? Style.withAlpha(root.iconColor, Style.tonalTintAlpha) : "transparent"

                        DIcon {
                            anchors.centerIn: parent
                            name: root.iconName
                            size: root.iconBox ? Style.iconSizeMedium : Style.iconSize
                            color: root.iconColor
                            // A pixel-snapped glyph lands elsewhere in a page drawn as one image, then jumps when the page is live again
                            smoothTransform: true
                        }
                    }
                }
            }

            Column {
                id: textColumn
                anchors.left: leadingArea.visible ? leadingArea.right : parent.left
                anchors.leftMargin: leadingArea.visible ? Style.spacingL : 0
                anchors.right: parent.right
                anchors.rightMargin: trailingArea.visible && !root.trailingFolded ? trailingArea.width + SettingsMetrics.rowContentSpacing : 0
                y: (parent.bandHeight - height) / 2
                spacing: Style.spacingXXS
                opacity: root.enabled ? 1 : SettingsMetrics.disabledOpacity
                visible: root.hasText

                StyledText {
                    id: titleText

                    readonly property bool resettable: root.resetInHeader && (root.modified || root.resetKeys.length > 0)
                    readonly property real chipTrailing: Style.spacingXS + Style.iconSizeSmall + SettingsMetrics.resetChipPaddingH
                    readonly property real firstLineHeight: lineCount > 0 ? contentHeight / lineCount : height

                    anchors.left: parent.left
                    width: parent.width - (resettable ? chipTrailing : 0)
                    text: root.title
                    font.pixelSize: Style.fontSizeMedium
                    font.weight: Style.fontWeightMedium
                    color: root.titleColor
                    wrapMode: root.singleLineTitle ? Text.NoWrap : Text.Wrap
                    elide: root.singleLineTitle ? Text.ElideRight : Text.ElideNone
                    visible: root.title !== ""
                    horizontalAlignment: Text.AlignLeft

                    // The chip bleeds past the title box on every side, so the title never moves when a row turns modified
                    Loader {
                        id: resetChipLoader
                        anchors.left: parent.left
                        anchors.leftMargin: -SettingsMetrics.resetChipPaddingH
                        y: -SettingsMetrics.resetChipPaddingV
                        z: -1
                        width: SettingsMetrics.resetChipPaddingH + titleText.contentWidth + titleText.chipTrailing
                        height: titleText.height + SettingsMetrics.resetChipPaddingV * 2
                        active: root.modified && root.resetInHeader && root.title !== ""

                        sourceComponent: StyledButton {
                            id: chip
                            radius: Style.fullRadius(width, height)
                            color: hovered || visualFocus || down ? SettingsMetrics.controlColor : Style.withAlpha(SettingsMetrics.controlColor, 0)
                            enabled: root.enabled

                            Behavior on color {
                                ColorAnimation {
                                    duration: SettingsMetrics.fadeDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                                }
                            }
                            Accessible.name: root.resetText
                            Accessible.description: root.title
                            onClicked: root.resetRequested()

                            FocusRing {
                                visible: chip.visualFocus
                            }

                            DIcon {
                                anchors.right: parent.right
                                anchors.rightMargin: SettingsMetrics.resetChipPaddingH - Style.spacingXXS
                                anchors.verticalCenter: parent.verticalCenter
                                name: root.resetIconName
                                size: Style.iconSizeSmall
                                color: root.supportingContentColor
                                smoothTransform: true
                            }

                            StateLayer {
                                control: chip
                                stateColor: root.contentColor
                                tooltipText: root.resetText
                            }
                        }
                    }
                }

                StyledText {
                    width: parent.width
                    text: root.subtitle
                    font.pixelSize: Style.fontSizeSmall
                    color: root.subtitleColor
                    wrapMode: Text.Wrap
                    visible: root.subtitle !== ""
                    horizontalAlignment: Text.AlignLeft
                }

                Row {
                    id: supportingSlot
                    topPadding: Style.spacingXS
                    spacing: Style.spacingXS
                    visible: children.length > 0
                }
            }

            Row {
                id: trailingArea
                anchors.right: parent.right
                y: {
                    if (root.trailingFolded)
                        return parent.textBand + root.bodyGap;
                    if (root.trailingOnTitleLine && titleText.visible)
                        return textColumn.y + (titleText.firstLineHeight - height) / 2;
                    return (parent.height - height) / 2;
                }
                spacing: Style.spacingS
                visible: trailingSlot.children.length > 0 || root.showChevron || root.trailingBadge !== ""

                Row {
                    id: trailingSlot
                    spacing: Style.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                }

                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    active: root.trailingBadge !== ""
                    sourceComponent: StyledText {
                        text: root.trailingBadge
                        font.pixelSize: Style.fontSizeSmall
                        color: root.trailingBadgeColor
                    }
                }

                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    active: root.showChevron
                    sourceComponent: DIcon {
                        name: "chevron_right"
                        size: Style.iconSize
                        color: root.supportingContentColor
                        smoothTransform: true
                        rotation: I18n.isRtl ? 180 : 0
                    }
                }
            }
        }

        Column {
            id: bodySlot
            readonly property bool isSettingsRowBody: true
            width: parent.width
            spacing: Style.spacingM
        }
    }
}
