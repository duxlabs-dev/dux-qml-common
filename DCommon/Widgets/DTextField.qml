import QtQuick
import QtQuick.Templates as T
import qs.DCommon.Common

Item {
    id: root

    property alias color: container.color
    property alias border: container.border
    property alias radius: container.radius
    property alias topLeftRadius: container.topLeftRadius
    property alias topRightRadius: container.topRightRadius
    property alias bottomLeftRadius: container.bottomLeftRadius
    property alias bottomRightRadius: container.bottomRightRadius

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    KeyNavigation.tab: keyNavigationTab
    KeyNavigation.backtab: keyNavigationBacktab

    onActiveFocusChanged: {
        if (!activeFocus)
            return;
        forceActiveFocus();
    }

    property alias text: textInput.text
    readonly property alias displayText: textInput.displayText
    property alias cursorPosition: textInput.cursorPosition
    property string placeholderText: ""
    property string labelText: ""
    property bool alwaysFloatLabel: false
    property real labelScaleLimit: 1
    readonly property real labelFitScale: Math.min(1, textInput.width / Math.max(1, labelGlyph.implicitWidth))
    property bool outlined: false
    // The row around it draws the container, and supporting text moves inside
    property bool embedded: false
    property bool isError: false
    property string supportingText: ""
    property string errorText: ""
    property alias readOnly: textInput.readOnly
    property alias font: textInput.font
    property alias textColor: textInput.color
    property int echoMode: TextInput.Normal
    property alias validator: textInput.validator
    property alias maximumLength: textInput.maximumLength
    property string leftIconName: ""
    property int leftIconSize: Style.iconSize
    property color leftIconColor: Style.onSurfaceVariant
    property color leftIconFocusedColor: expressive ? Style.primary : leftIconColor
    property Component leadingContent: null
    property bool showClearButton: false
    property bool showPasswordToggle: false
    property real rightAccessoryWidth: 0
    property bool passwordVisible: false
    readonly property bool imeShielded: echoMode === TextInput.Password && !passwordVisible && !textInput.readOnly
    readonly property bool inputFocused: textInput.activeFocus || imeSink.activeFocus
    readonly property bool composing: textInput.inputMethodComposing || imeSink.inputMethodComposing
    readonly property string preeditText: imeShielded ? imeSink.preeditText : textInput.preeditText
    property bool usePopupTransparency: !Style.isFloatingWindow(root)
    property color backgroundColor: Style.controlSurface
    property color focusedBorderColor: expressive ? Style.focusRingColor : normalBorderColor
    property color normalBorderColor: expressive ? Style.outlineMedium : Style.outlineVariant
    property color placeholderColor: Style.onSurfaceVariant
    property bool hidePlaceholderOnFocus: true
    property real borderWidth: {
        if (expressive)
            return Style.layerOutlineWidth;
        return outlined ? Style.outlineWidth : 0;
    }
    property real focusedBorderWidth: {
        if (!expressive)
            return borderWidth;
        return Style.focusRingWidth > 0 ? Math.max(Style.outlineWidth, Style.focusRingWidth) : Style.layerOutlineWidth;
    }
    property real cornerRadius: expressive ? Style.cornerRadiusXL : Style.cornerRadiusL
    property real controlHeight: expressive ? Style.buttonHeightM : Style.iconButtonSize
    property real fieldHeight: labelled ? Style.fieldHeightLarge : Style.fieldHeight
    property bool expressive: false
    property bool morph: false
    property bool busy: false
    property bool showAcceptButton: false
    property string acceptButtonName: ""
    property Component trailingContent: null
    property real shakeOffset: 0
    property int typedCount: 0
    readonly property var morphShapes: ["cookie4", "clover4", "sunny", "cookie9", "softBurst", "pentagon", "oval", "cookie6"]
    readonly property real morphSize: controlHeight - Style.spacingS * 2
    readonly property bool morphShown: expressive && morph
    readonly property int spatialDuration: Style.reduceMotion ? 0 : Style.expressiveDurations.expressiveFastSpatial
    readonly property int settleDuration: Style.reduceMotion ? 0 : Style.expressiveDurations.expressiveDefaultSpatial
    readonly property int effectsDuration: Style.reduceMotion ? 0 : Style.expressiveDurations.expressiveEffects

    readonly property bool labelled: labelText !== "" && !expressive
    readonly property bool errorShown: isError && labelled && errorText !== ""
    readonly property bool formField: outlined || labelled || embedded
    readonly property real accessorySize: formField ? Math.min(controlHeight, Style.fieldHeightLarge) : Style.buttonHeightXS
    property real contentPadding: formField ? Style.spacingL : Style.spacingM
    readonly property real leftPadding: {
        if (morphShown)
            return Style.spacingS + morphSize + Style.spacingM;
        if (leadingLoader.item)
            return contentPadding + leadingLoader.width + Style.spacingS;
        return contentPadding + (leftIconName ? leftIconSize + contentPadding : 0);
    }
    readonly property real rightPadding: {
        let p = Style.spacingS + rightAccessoryWidth;
        if (showPasswordToggle)
            p += accessorySize + Style.spacingXS;
        if (showClearButton && (text.length > 0 || composing))
            p += accessorySize + Style.spacingXS;
        return p;
    }
    property real topPadding: Style.spacingS
    property real bottomPadding: Style.spacingS
    property bool ignoreLeftRightKeys: false
    property bool ignoreUpDownKeys: false
    property bool ignoreTabKeys: false
    property var keyForwardTargets: []
    property Item keyNavigationTab: null
    property Item keyNavigationBacktab: null

    signal textEdited
    signal editingFinished
    signal cleared
    signal accepted
    signal focusStateChanged(bool hasFocus)

    function getActiveFocus() {
        return inputFocused;
    }
    function setFocus(value) {
        textInput.focus = value;
    }
    function forceActiveFocus() {
        (imeShielded ? imeSink : textInput).forceActiveFocus();
    }
    function selectAll() {
        textInput.selectAll();
    }
    function select(start, end) {
        textInput.select(start, end);
    }
    function clear() {
        if (composing)
            Qt.inputMethod.reset();
        textInput.clear();
    }
    function commitInputMethod() {
        if (composing)
            Qt.inputMethod.commit();
    }
    function insertText(str) {
        textInput.insert(textInput.cursorPosition, str);
    }
    function backspace() {
        if (textInput.selectedText.length > 0) {
            textInput.remove(textInput.selectionStart, textInput.selectionEnd);
            return;
        }
        if (textInput.cursorPosition === 0)
            return;
        textInput.remove(textInput.cursorPosition - 1, textInput.cursorPosition);
    }
    function shake() {
        if (!shakeLoader.item)
            return;
        shakeLoader.item.restart();
    }

    readonly property real labelLineHeight: Math.max(Style.outlinedFieldLabelLineHeight, Math.ceil(Style.fontSizeSmall * 4 / 3))
    readonly property bool labelFloated: root.alwaysFloatLabel || root.inputFocused || text.length > 0 || root.composing || root.errorShown
    readonly property real labelProgress: Math.max(0, Math.min(1, labelMotion.value))
    readonly property real labelTop: Math.max(0, (containerHeight - labelLineHeight - textInput.contentHeight) / 2)
    readonly property string shownPlaceholderText: errorShown || (expressive && labelText) ? labelText : placeholderText
    readonly property string shownSupportingText: {
        if (isError && errorText && !labelled)
            return errorText;
        return supportingText || (expressive && labelText ? placeholderText : "");
    }
    readonly property real supportingGap: expressive ? Style.spacingXS : Style.spacingXXS
    readonly property real supportingHeight: shownSupportingText ? supportingLabel.implicitHeight + supportingGap : 0
    readonly property real containerHeight: height - supportingHeight
    readonly property real supportingTop: {
        if (!embedded)
            return containerHeight + supportingGap;
        const floatedTop = containerHeight + supportingGap - labelTop;
        if (!labelled)
            return floatedTop;
        const restingTop = (containerHeight + labelLineHeight) / 2 + supportingGap;
        return restingTop + (floatedTop - restingTop) * labelProgress;
    }
    readonly property real boxHeight: embedded ? height : containerHeight
    readonly property real containerImplicitHeight: {
        const inputHeight = textInput.contentHeight + topPadding + bottomPadding;
        if (labelled)
            return Math.max(controlHeight, fieldHeight, inputHeight + labelLineHeight);
        if (embedded)
            return Math.max(fieldHeight, inputHeight);
        if (outlined)
            return Math.max(controlHeight, inputHeight);
        return expressive ? controlHeight : fieldHeight;
    }
    readonly property bool placeholderVisible: {
        if (textInput.text.length > 0 || composing)
            return false;
        if (labelled)
            return labelFloated;
        return outlined || embedded || expressive || !hidePlaceholderOnFocus || !inputFocused;
    }
    readonly property bool errorIconVisible: isError && labelled && !showPasswordToggle && !showClearButton && !showAcceptButton && trailingContent === null && rightAccessoryWidth === 0
    readonly property color accessoryColor: isError && formField ? Style.error : Style.onSurfaceVariant
    readonly property color fillColor: {
        if (outlined || embedded)
            return Style.withAlpha(Style.surfaceText, 0);
        if (!enabled && labelled)
            return Style.onSurface_10;
        return Style.foregroundColor(backgroundColor, !usePopupTransparency);
    }
    readonly property color hoveredFillColor: {
        if (outlined || embedded)
            return Style.surfaceHover;
        return fillColor.a > 0 && !expressive ? Qt.tint(fillColor, Style.surfaceHover) : fillColor;
    }
    readonly property color containerColor: {
        const base = fieldHover.hovered ? hoveredFillColor : fillColor;
        if (!isError || outlined || morphShown)
            return base;
        return embedded || base.a === 0 ? Style.errorHover : Qt.tint(base, Style.errorHover);
    }

    width: Style.fieldDefaultWidth
    implicitHeight: containerImplicitHeight + supportingHeight
    height: implicitHeight

    Component.onCompleted: {
        labelMotion.snapTo(labelFloated ? 1 : 0);
        placeholderMotion.snapTo(placeholderVisible ? 1 : 0);
    }
    onLabelFloatedChanged: labelMotion.retarget(labelFloated ? 1 : 0)
    onInputFocusedChanged: focusStateChanged(inputFocused)
    onImeShieldedChanged: {
        if (imeShielded && textInput.activeFocus) {
            imeSink.forceActiveFocus();
            return;
        }
        if (!imeShielded && imeSink.activeFocus)
            textInput.forceActiveFocus();
    }
    onTextChanged: {
        const grew = text.length > typedCount;
        typedCount = text.length;
        if (grew && morphLoader.item)
            morphLoader.item.pulse();
    }
    transform: Translate {
        x: root.shakeOffset
    }

    SpringMotion {
        id: labelMotion
        enabled: root.labelled
        stiffness: Style.springPreset("fastSpatial").stiffness
        damping: Style.springPreset("fastSpatial").damping
    }

    HoverHandler {
        id: fieldHover
        enabled: root.enabled
        cursorShape: Qt.IBeamCursor
    }

    StyledRect {
        id: container

        readonly property bool errorStroke: root.isError && root.borderWidth > 0 && !root.morphShown

        width: root.width
        height: root.boxHeight
        radius: root.cornerRadius
        color: root.containerColor
        border.color: {
            if (!root.enabled && root.formField)
                return Style.onSurface_10;
            if (errorStroke)
                return Style.error;
            return root.inputFocused ? root.focusedBorderColor : root.normalBorderColor;
        }
        border.width: root.inputFocused ? root.focusedBorderWidth : root.borderWidth

        Behavior on color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }

        Behavior on border.color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }

        Behavior on border.width {
            DAnim {
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        onPressed: root.forceActiveFocus()
    }

    Loader {
        id: morphLoader

        anchors.left: parent.left
        anchors.leftMargin: Style.spacingS
        anchors.verticalCenter: textInput.verticalCenter
        active: root.morphShown
        visible: active
        width: root.morphSize
        height: root.morphSize
        sourceComponent: Item {
            function pulse() {
                morphPulse.restart();
            }

            DMaterialShape {
                id: morphShape

                anchors.fill: parent
                shape: root.morphShapes[root.text.length % root.morphShapes.length]
                color: root.isError ? Style.errorContainer : Style.primaryContainer

                SequentialAnimation {
                    id: morphPulse
                    NumberAnimation {
                        target: morphShape
                        property: "scale"
                        to: 1.15
                        duration: root.spatialDuration / 2
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
                    }
                    NumberAnimation {
                        target: morphShape
                        property: "scale"
                        to: 1
                        duration: root.settleDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                    }
                }

                Behavior on color {
                    DColorAnim {
                        duration: root.effectsDuration
                        easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                    }
                }
            }

            Loader {
                anchors.fill: parent
                active: root.busy
                sourceComponent: DLoadingIndicator {
                    size: root.morphSize
                    contained: true
                }
            }

            DIcon {
                anchors.centerIn: parent
                name: root.leftIconName
                size: Style.iconSizeSmall
                color: root.isError ? Style.onErrorContainer : Style.onPrimaryContainer
                visible: !root.busy && root.leftIconName !== ""
            }
        }
    }

    DIcon {
        id: leftIcon

        anchors.left: parent.left
        anchors.leftMargin: root.contentPadding
        y: (root.boxHeight - height) / 2
        name: leftIconName
        size: leftIconSize
        color: {
            if (root.formField && !root.enabled)
                return Style.onSurface_38;
            return root.inputFocused ? root.leftIconFocusedColor : root.leftIconColor;
        }
        visible: leftIconName !== "" && !leadingLoader.item && !root.morphShown
    }

    Loader {
        id: leadingLoader

        anchors.left: parent.left
        anchors.leftMargin: root.contentPadding
        y: (root.boxHeight - height) / 2
        active: root.leadingContent !== null && !root.morphShown
        sourceComponent: root.leadingContent
    }

    Item {
        id: fieldLabel

        readonly property real fitScale: Math.min(root.labelFitScale, root.labelScaleLimit)
        readonly property real textScale: Math.min(fitScale, 1 + (Style.fontSizeSmall / labelGlyph.font.pixelSize - 1) * root.labelProgress)
        readonly property real restTop: (root.containerHeight - height) / 2

        anchors.left: parent.left
        anchors.leftMargin: root.leftPadding
        y: restTop + (root.labelTop - restTop) * root.labelProgress
        width: labelGlyph.width * textScale
        height: root.labelLineHeight
        visible: root.labelled && !root.errorShown

        StyledText {
            id: labelGlyph

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.alignWhenCentered: false
            width: implicitWidth
            text: root.labelText
            font.pixelSize: root.font.pixelSize
            scale: fieldLabel.textScale
            renderType: resolvedRenderType === Text.NativeRendering ? Text.QtRendering : resolvedRenderType
            transformOrigin: I18n.isRtl ? Item.Right : Item.Left
            color: {
                if (!root.enabled)
                    return Style.onSurface_38;
                return root.isError ? Style.error : Style.onSurfaceVariant;
            }
            wrapMode: Text.NoWrap
            maximumLineCount: 1
            elide: Text.ElideNone

            Behavior on color {
                enabled: !Style.reduceMotion
                DColorAnim {
                    duration: Style.expressiveDurations.expressiveFastEffects
                    easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
                }
            }
        }
    }

    StyledText {
        anchors.left: textInput.left
        anchors.right: textInput.right
        y: root.labelTop
        height: root.labelLineHeight
        visible: root.errorShown
        text: root.errorText
        font.pixelSize: Style.fontSizeSmall
        color: root.enabled ? Style.error : Style.onSurface_38
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    TextInput {
        id: imeSink

        x: textInput.x + textInput.cursorRectangle.x
        y: textInput.y + textInput.cursorRectangle.y
        width: 1
        height: textInput.cursorRectangle.height
        opacity: 0
        activeFocusOnPress: false
        activeFocusOnTab: root.enabled && root.imeShielded
        Accessible.ignored: true
        cursorDelegate: Item {}
        // Password echo strips ImhHiddenText (QTBUG-88367); NoEcho keeps it so the input method sees a password field
        echoMode: TextInput.NoEcho
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        Keys.forwardTo: [textInput]
        onTextChanged: {
            if (text.length === 0)
                return;
            const committed = text;
            text = "";
            if (textInput.selectedText.length > 0)
                textInput.remove(textInput.selectionStart, textInput.selectionEnd);
            textInput.insert(textInput.cursorPosition, committed);
        }
    }

    T.TextField {
        id: textInput

        background: null
        padding: 0

        anchors.left: parent.left
        anchors.leftMargin: root.leftPadding
        anchors.right: rightButtonsRow.visible ? rightButtonsRow.left : parent.right
        anchors.rightMargin: rightButtonsRow.visible ? Style.spacingS : root.contentPadding + root.rightAccessoryWidth
        anchors.top: parent.top
        anchors.topMargin: root.labelled ? root.labelTop + root.labelLineHeight : root.topPadding
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.supportingHeight + (root.labelled ? root.labelTop : root.bottomPadding)
        font.pixelSize: Style.fontSizeMedium
        font.family: Style.fontFamily
        font.weight: Style.fontWeight
        color: root.formField && !root.enabled ? Style.onSurface_38 : Style.surfaceText
        selectionColor: Style.primary
        selectedTextColor: Style.onPrimary
        horizontalAlignment: TextInput.AlignLeft
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        echoMode: root.passwordVisible && root.echoMode === TextInput.Password ? TextInput.Normal : root.echoMode
        passwordCharacter: Style.passwordMaskCharacter
        clip: true
        activeFocusOnTab: root.enabled && !root.imeShielded
        cursorVisible: root.inputFocused
        Accessible.name: root.Accessible.name || root.labelText || root.placeholderText
        Accessible.description: (root.isError && root.errorText) || root.supportingText || root.Accessible.description
        cursorDelegate: DTextCursor {
            id: fieldCursor

            color: {
                if (root.expressive)
                    return textInput.color;
                return root.isError ? Style.error : Style.primary;
            }
            x: textInput.cursorRectangle.x
            y: textInput.cursorRectangle.y
            height: textInput.cursorRectangle.height
            shown: root.inputFocused

            readonly property int inputCursorPosition: textInput.cursorPosition
            readonly property string inputText: textInput.text

            onInputCursorPositionChanged: resetBlink()
            onInputTextChanged: resetBlink()
        }
        KeyNavigation.tab: root.keyNavigationTab
        KeyNavigation.backtab: root.keyNavigationBacktab
        onTextChanged: root.textEdited()
        onEditingFinished: root.editingFinished()
        onAccepted: root.accepted()
        onActiveFocusChanged: {
            if (activeFocus && root.imeShielded)
                imeSink.forceActiveFocus();
        }
        Keys.forwardTo: root.keyForwardTargets
        Keys.onLeftPressed: event => {
            event.accepted = root.ignoreLeftRightKeys;
        }
        Keys.onRightPressed: event => {
            event.accepted = root.ignoreLeftRightKeys;
        }
        Keys.onPressed: event => {
            if (root.ignoreTabKeys && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
                event.accepted = false;
                for (var i = 0; i < root.keyForwardTargets.length; i++) {
                    if (root.keyForwardTargets[i])
                        root.keyForwardTargets[i].Keys.pressed(event);
                }
                return;
            }
            if (root.ignoreUpDownKeys && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
                event.accepted = false;
                for (var i = 0; i < root.keyForwardTargets.length; i++) {
                    if (root.keyForwardTargets[i])
                        root.keyForwardTargets[i].Keys.pressed(event);
                }
                return;
            }
            if ((event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && root.keyForwardTargets.length > 0) {
                for (var i = 0; i < root.keyForwardTargets.length; i++) {
                    if (root.keyForwardTargets[i])
                        root.keyForwardTargets[i].Keys.pressed(event);
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.IBeamCursor
            acceptedButtons: Qt.NoButton
        }
    }

    Row {
        id: rightButtonsRow

        anchors.right: parent.right
        anchors.rightMargin: {
            if (root.formField)
                return root.contentPadding - (root.accessorySize - Style.iconSize) / 2 + root.rightAccessoryWidth;
            return (root.expressive ? Style.spacingXS : Style.spacingS) + root.rightAccessoryWidth;
        }
        y: (root.boxHeight - height) / 2
        spacing: root.formField || root.expressive ? 0 : Style.spacingXS
        visible: showPasswordToggle || (showClearButton && !readOnly && (text.length > 0 || composing)) || trailingContent !== null || showAcceptButton || errorIconVisible || (busy && expressive && !morph)

        Loader {
            active: root.showPasswordToggle
            visible: active && (!root.expressive || root.text.length > 0 || root.passwordVisible)
            sourceComponent: DActionButton {
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: root.passwordVisible
                Accessible.name: root.passwordVisible ? I18n.tr("Hide password", "Accessible name for the password visibility button") : I18n.tr("Show password", "Accessible name for the password visibility button")
                buttonSize: root.accessorySize
                iconName: root.passwordVisible ? "visibility_off" : "visibility"
                iconSize: root.formField ? Style.iconSize : Style.iconSizeSmall
                iconColor: root.accessoryColor
                onClicked: root.passwordVisible = !root.passwordVisible
            }
        }

        Loader {
            active: root.showClearButton && !root.readOnly
            visible: active && (root.text.length > 0 || root.composing)
            sourceComponent: DActionButton {
                focusPolicy: Qt.TabFocus
                objectName: "clearButton"
                Accessible.name: I18n.tr("Clear")
                buttonSize: root.accessorySize
                iconName: "close"
                iconSize: root.formField ? Style.iconSize : Style.iconSizeSmall
                iconColor: root.accessoryColor
                onClicked: {
                    root.cleared();
                    root.clear();
                }
            }
        }

        Loader {
            active: root.errorIconVisible
            visible: active
            sourceComponent: Item {
                width: root.accessorySize
                height: root.accessorySize

                DIcon {
                    anchors.centerIn: parent
                    name: "error"
                    size: Style.iconSize
                    color: Style.error
                }
            }
        }

        Loader {
            active: root.trailingContent !== null
            visible: active
            anchors.verticalCenter: parent.verticalCenter
            sourceComponent: root.trailingContent
        }

        Loader {
            active: root.busy && root.expressive && !root.morph
            visible: active
            anchors.verticalCenter: parent.verticalCenter
            sourceComponent: Item {
                width: root.accessorySize
                height: root.accessorySize

                DLoadingIndicator {
                    anchors.centerIn: parent
                    size: Style.iconSize
                }
            }
        }

        Loader {
            active: root.showAcceptButton
            visible: active && !root.busy
            sourceComponent: DActionButton {
                focusPolicy: Qt.TabFocus
                Accessible.name: root.acceptButtonName
                buttonSize: root.accessorySize
                iconName: "keyboard_return"
                iconSize: root.formField ? Style.iconSize : Style.iconSizeSmall
                iconColor: Style.onSurfaceVariant
                enabled: root.enabled
                onClicked: root.accepted()
            }
        }
    }

    Item {
        anchors.fill: textInput
        visible: textInput.text.length === 0 && !root.composing && opacity > 0
        opacity: {
            if (root.labelled)
                return Math.max(0, Math.min(1, placeholderMotion.value));
            return root.placeholderVisible ? 1 : 0;
        }

        StyledText {
            anchors.fill: parent
            text: root.shownPlaceholderText
            font: textInput.font
            color: root.formField && !root.enabled ? Style.onSurface_38 : placeholderColor
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: textInput.verticalAlignment
            wrapMode: Text.NoWrap
            maximumLineCount: 1
            elide: I18n.isRtl ? Text.ElideLeft : Text.ElideRight
        }
    }

    StyledText {
        id: supportingLabel
        anchors.left: parent.left
        anchors.right: root.embedded ? textInput.right : parent.right
        anchors.leftMargin: root.embedded ? root.leftPadding : root.contentPadding
        anchors.rightMargin: root.embedded ? 0 : root.contentPadding
        y: root.supportingTop
        visible: root.shownSupportingText !== ""
        text: root.shownSupportingText
        horizontalAlignment: Text.AlignLeft
        font.pixelSize: Style.fontSizeSmall
        lineHeightMode: Text.FixedHeight
        lineHeight: root.labelLineHeight
        color: {
            if (!root.enabled)
                return Style.onSurface_38;
            return root.isError && !root.errorShown ? Style.error : Style.onSurfaceVariant;
        }
        wrapMode: Text.WordWrap
    }

    SpringMotion {
        id: placeholderMotion
        enabled: root.labelled
        stiffness: Style.springPreset(root.placeholderVisible ? "slowEffects" : "fastEffects").stiffness
        damping: Style.springPreset(root.placeholderVisible ? "slowEffects" : "fastEffects").damping
    }

    onPlaceholderVisibleChanged: placeholderMotion.retarget(placeholderVisible ? 1 : 0)

    Loader {
        id: shakeLoader
        active: root.expressive
        sourceComponent: SequentialAnimation {
            NumberAnimation {
                target: root
                property: "shakeOffset"
                to: Style.spacingS
                duration: root.spatialDuration / 3
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
            }
            NumberAnimation {
                target: root
                property: "shakeOffset"
                to: -Style.spacingS
                duration: root.spatialDuration / 3
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
            }
            NumberAnimation {
                target: root
                property: "shakeOffset"
                to: 0
                duration: root.spatialDuration / 3
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
            }
        }
    }
}
