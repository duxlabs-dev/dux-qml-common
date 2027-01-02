pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import qs.DCommon.Common

FocusScope {
    id: root

    property int hour: 7
    property int minute: 0
    property bool is24Hour: false
    // "dial" or "scroll". The keyboard button swaps either one for typed input and back
    property string variant: "dial"
    property string title: ""
    property bool inputMode: false
    property real faceSize: Math.min(Style.clockFaceSize, height - chromeHeight)

    signal accepted(int hour, int minute)
    signal rejected

    readonly property bool opened: _opened
    property bool _opened: false
    property int _hour: 7
    property int _minute: 0
    property bool _minuteMode: false
    property bool _inputMode: false
    property bool _dragging: false
    property string _digitBuffer: ""

    readonly property bool scrolling: variant === "scroll" && !_inputMode
    readonly property bool dialing: variant !== "scroll" && !_inputMode
    readonly property Item hourField: dialing ? hourDigit : hourEditor.item
    readonly property Item minuteField: dialing ? minuteDigit : minuteEditor.item
    readonly property string timeError: _inputMode ? (hourEditor.item?.errorText || minuteEditor.item?.errorText || "") : ""
    readonly property bool timeValid: !_inputMode || !!(hourEditor.item?.acceptable && minuteEditor.item?.acceptable)

    Accessible.role: Accessible.Dialog
    Accessible.name: title || I18n.tr("Select time")

    on_MinuteModeChanged: {
        _digitBuffer = "";
        digitBufferTimer.stop();
        if (!_minuteMode) {
            minuteHoldTimer.stop();
            faceArea.preciseDrag = false;
        }
    }

    readonly property real chromeHeight: Style.spacingM * 5 + Style.scrollFieldHeight + actionRow.implicitHeight + (title ? titleText.implicitHeight + Style.spacingM : 0)
    readonly property real digitWidth: is24Hour && dialing ? Style.timeFieldWideWidth : Style.scrollFieldWidth
    readonly property real outerRingRadius: faceSize * Style.clockOuterRingRatio
    readonly property real innerRingRadius: faceSize * Style.clockInnerRingRatio
    readonly property real numberSize: Style.clockHandleSize
    readonly property bool isPm: _hour >= 12
    readonly property int displayHour: is24Hour ? _hour : ((_hour % 12) === 0 ? 12 : _hour % 12)
    readonly property real handAngle: _minuteMode ? _minute * 6 : (_hour % 12) * 30
    readonly property real handLength: (!_minuteMode && is24Hour && isPm) ? innerRingRadius : outerRingRadius

    function pad(v) {
        return (v < 10 ? "0" : "") + v;
    }

    function open() {
        _hour = Math.max(0, Math.min(23, hour));
        _minute = Math.max(0, Math.min(59, minute));
        _minuteMode = false;
        _inputMode = inputMode;
        clearTyped();
        _opened = true;
        hourField.forceActiveFocus();
    }

    function toggleInputMode(focusReason) {
        _inputMode = !_inputMode;
        (_minuteMode ? minuteField : hourField).forceActiveFocus(focusReason);
    }

    function close() {
        clearTyped();
        _opened = false;
    }

    function confirm() {
        if (!timeValid)
            return;
        accepted(_hour, _minute);
        close();
    }

    function setPeriod(pm) {
        const base = _hour % 12;
        _hour = pm ? base + 12 : base;
    }

    function setDisplayHour(value) {
        if (is24Hour) {
            _hour = value;
            return;
        }
        _hour = value % 12 + (isPm ? 12 : 0);
    }

    function switchToMinutes() {
        advanceTimer.stop();
        _minuteMode = true;
        if (hourField.activeFocus)
            minuteField.forceActiveFocus(hourField.visualFocus ? Qt.TabFocusReason : Qt.OtherFocusReason);
    }

    function handleDigitInput(digit) {
        if (!_minuteMode && advanceTimer.running)
            switchToMinutes();
        if (_minuteMode) {
            if (_digitBuffer === "") {
                _minute = digit;
                if (digit <= 5) {
                    _digitBuffer = String(digit);
                    digitBufferTimer.restart();
                } else {
                    digitBufferTimer.stop();
                }
                return;
            }
            const nextMinute = parseInt(_digitBuffer, 10) * 10 + digit;
            _digitBuffer = "";
            digitBufferTimer.stop();
            _minute = nextMinute;
            return;
        }

        if (is24Hour) {
            if (_digitBuffer === "") {
                _hour = digit;
                if (digit <= 2) {
                    _digitBuffer = String(digit);
                    digitBufferTimer.restart();
                } else {
                    digitBufferTimer.stop();
                    advanceTimer.restart();
                }
                return;
            }
            const candidate = parseInt(_digitBuffer, 10) * 10 + digit;
            _digitBuffer = "";
            digitBufferTimer.stop();
            if (candidate <= 23) {
                _hour = candidate;
                advanceTimer.restart();
                return;
            }
            switchToMinutes();
            handleDigitInput(digit);
            return;
        }

        if (_digitBuffer === "") {
            if (digit === 0) {
                _digitBuffer = "0";
                digitBufferTimer.restart();
                return;
            }
            setDisplayHour(digit);
            if (digit === 1) {
                _digitBuffer = "1";
                digitBufferTimer.restart();
            } else {
                digitBufferTimer.stop();
                advanceTimer.restart();
            }
            return;
        }

        const prefix = _digitBuffer;
        _digitBuffer = "";
        digitBufferTimer.stop();
        if (prefix === "0") {
            if (digit >= 1) {
                setDisplayHour(digit);
                advanceTimer.restart();
            } else {
                _digitBuffer = "0";
                digitBufferTimer.restart();
            }
            return;
        }

        if (digit <= 2) {
            setDisplayHour(10 + digit);
            advanceTimer.restart();
            return;
        }
        switchToMinutes();
        handleDigitInput(digit);
    }

    function clearTyped() {
        _digitBuffer = "";
        digitBufferTimer.stop();
        advanceTimer.stop();
    }

    function angleFromPoint(x, y) {
        const dx = x - faceSize / 2;
        const dy = y - faceSize / 2;
        return (Math.atan2(dy, dx) * 180 / Math.PI + 90 + 360) % 360;
    }

    function distanceFromCenter(x, y) {
        const dx = x - faceSize / 2;
        const dy = y - faceSize / 2;
        return Math.sqrt(dx * dx + dy * dy);
    }

    function applyPoint(x, y, snap) {
        _digitBuffer = "";
        digitBufferTimer.stop();
        const angle = angleFromPoint(x, y);
        if (_minuteMode) {
            _minute = snap ? (Math.round(angle / 30) * 5 % 60) : (Math.round(angle / 6) % 60);
            return;
        }
        const dist = distanceFromCenter(x, y);
        const threshold = (outerRingRadius + innerRingRadius) / 2;
        const step = Math.round(angle / 30) % 12;
        const afternoon = is24Hour ? dist < threshold : isPm;
        _hour = afternoon ? step + 12 : step;
    }

    anchors.fill: parent
    visible: opacity > 0
    opacity: _opened ? 1 : 0
    z: 1000

    Behavior on opacity {
        DAnim {
            duration: Style.expressiveDurations.expressiveEffects
            easing.bezierCurve: Style.expressiveCurves.expressiveEffects
        }
    }

    Keys.onPressed: event => {
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            root.handleDigitInput(event.key - Qt.Key_0);
            event.accepted = true;
            return;
        }
        switch (event.key) {
        case Qt.Key_Backspace:
            root._digitBuffer = "";
            digitBufferTimer.stop();
            break;
        case Qt.Key_Escape:
            root.rejected();
            root.close();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.confirm();
            break;
        case Qt.Key_Up:
        case Qt.Key_Right:
            root.nudge(1);
            break;
        case Qt.Key_Down:
        case Qt.Key_Left:
            root.nudge(-1);
            break;
        case Qt.Key_A:
            root.setPeriod(false);
            break;
        case Qt.Key_P:
            root.setPeriod(true);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    function nudge(direction) {
        _digitBuffer = "";
        digitBufferTimer.stop();
        if (_minuteMode) {
            _minute = (_minute + direction + 60) % 60;
            return;
        }
        _hour = (_hour + direction + 24) % 24;
    }

    Component {
        id: hourWheel

        DScrollField {
            from: root.is24Hour ? 0 : 1
            to: root.is24Hour ? 23 : 12
            value: root.displayHour
            Accessible.name: I18n.tr("Hour")
            KeyNavigation.backtab: okButton
            onMoved: value => {
                root.clearTyped();
                root.setDisplayHour(value);
            }
            onActiveFocusChanged: {
                if (activeFocus)
                    root._minuteMode = false;
            }
        }
    }

    Component {
        id: minuteWheel

        DScrollField {
            value: root._minute
            Accessible.name: I18n.tr("Minute")
            onMoved: value => {
                root.clearTyped();
                root._minute = value;
            }
            onActiveFocusChanged: {
                if (activeFocus)
                    root._minuteMode = true;
            }
        }
    }

    Component {
        id: hourInput

        TimeInput {
            from: root.is24Hour ? 0 : 1
            to: root.is24Hour ? 23 : 12
            number: root.displayHour
            Accessible.name: I18n.tr("Hour")
            KeyNavigation.backtab: okButton
            onTyped: value => root.setDisplayHour(value)
            onCompleted: root.minuteField.forceActiveFocus(Qt.TabFocusReason)
            onActiveFocusChanged: {
                if (activeFocus)
                    root._minuteMode = false;
            }
        }
    }

    Component {
        id: minuteInput

        TimeInput {
            to: 59
            number: root._minute
            Accessible.name: I18n.tr("Minute")
            onTyped: value => root._minute = value
            onActiveFocusChanged: {
                if (activeFocus)
                    root._minuteMode = true;
            }
        }
    }

    component TimeInput: T.TextField {
        id: input

        property int from: 0
        property int to: 59
        property int number: 0
        readonly property bool acceptable: inRange(text)
        readonly property bool showError: !acceptable && (!activeFocus || text.length === maximumLength)

        readonly property string errorText: showError ? Accessible.name + ": " + from + "–" + to : ""

        signal typed(int value)
        signal completed

        function inRange(digits) {
            return digits !== "" && Number(digits) >= from && Number(digits) <= to;
        }

        function restore() {
            text = root.pad(number);
        }

        implicitWidth: root.digitWidth
        implicitHeight: Style.scrollFieldHeight
        Accessible.description: errorText
        maximumLength: 2
        validator: RegularExpressionValidator {
            regularExpression: /\d*/
        }
        inputMethodHints: Qt.ImhDigitsOnly
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        font.pixelSize: Style.fontSizeDisplayLarge
        font.family: Style.fontFamily
        font.weight: Style.fontWeightMedium
        selectionColor: Style.primary
        selectedTextColor: Style.onPrimary
        color: activeFocus && !showError ? Style.primary : Style.onSurface
        Component.onCompleted: restore()
        onNumberChanged: {
            if (text !== "" && Number(text) === number)
                return;
            restore();
            if (activeFocus)
                selectAll();
        }
        onActiveFocusChanged: {
            if (activeFocus) {
                selectAll();
                return;
            }
            if (text === "" || inRange(text))
                restore();
        }
        onTextEdited: {
            if (!inRange(text))
                return;
            const value = Number(text);
            typed(value);
            if (text.length === maximumLength || value * 10 > to)
                completed();
        }
        Keys.onPressed: event => {
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            switch (event.key) {
            case Qt.Key_A:
                root.setPeriod(false);
                break;
            case Qt.Key_P:
                root.setPeriod(true);
                break;
            case Qt.Key_Left:
                if (cursorPosition > 0 || selectedText !== "")
                    return;
                break;
            case Qt.Key_Right:
                if (cursorPosition < length || selectedText !== "")
                    return;
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        cursorDelegate: DTextCursor {
            x: input.cursorRectangle.x
            y: input.cursorRectangle.y
            height: input.cursorRectangle.height
            color: input.showError ? Style.error : Style.primary
            shown: input.cursorVisible
        }

        background: StyledRect {
            radius: Style.cornerRadiusL
            color: input.hovered ? Qt.tint(Style.chipSurface, Style.surfaceHover) : Style.chipSurface
            border.width: input.activeFocus || input.showError ? Style.outlineWidthFocused : 0
            border.color: input.showError ? Style.error : Style.primary
        }
    }

    component TimeDigit: StyledButton {
        id: digit

        property bool selected: false
        property int number: 0

        signal picked

        Accessible.description: root.pad(number)
        Keys.forwardTo: [root]
        Layout.preferredWidth: root.digitWidth
        Layout.preferredHeight: Style.scrollFieldHeight
        radius: Style.cornerRadiusL
        color: Style.chipSurface
        border.width: selected ? Style.outlineWidthFocused : 0
        border.color: Style.primary
        onClicked: picked()
        onActiveFocusChanged: {
            if (activeFocus)
                picked();
        }

        NumericText {
            anchors.centerIn: parent
            text: root.pad(digit.number)
            reserveText: "00"
            font.pixelSize: Style.fontSizeDisplayLarge
            font.weight: Style.fontWeightMedium
            color: digit.selected ? Style.primary : Style.onSurface

            Behavior on color {
                enabled: !Style.reduceMotion
                DColorAnim {
                    duration: Style.expressiveDurations.expressiveEffects
                    easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                }
            }
        }

        StateLayer {
            control: digit
        }

        FocusRing {
            visible: digit.visualFocus
        }
    }

    component PeriodButton: StyledButton {
        id: period

        required property bool pm
        required property Item other

        checkable: true
        checked: root.isPm === pm
        focusPolicy: activeFocus || checked ? Qt.StrongFocus : Qt.ClickFocus
        Accessible.role: Accessible.RadioButton
        Accessible.name: text
        Layout.preferredWidth: (Style.scrollFieldHeight - Style.spacingS) / 2
        Layout.preferredHeight: (Style.scrollFieldHeight - Style.spacingS) / 2
        radius: checked || (down && Style.shapeMorph) || !Style.pillControls ? Style.cornerRadiusL : Style.fullRadius(width, height)
        color: checked ? Style.primaryContainer : Style.chipSurface
        onClicked: root.setPeriod(pm)
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Left:
            case Qt.Key_Right:
            case Qt.Key_Up:
            case Qt.Key_Down:
                root.setPeriod(!pm);
                other.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
        }

        Behavior on radius {
            enabled: !Style.reduceMotion
            DAnim {
                duration: Style.expressiveDurations.expressiveFastSpatial
                easing.bezierCurve: Style.expressiveCurves.expressiveFastSpatial
            }
        }

        Behavior on color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }

        StyledText {
            anchors.centerIn: parent
            text: period.text
            font.pixelSize: Style.fontSizeLarge
            font.weight: period.checked ? Style.fontWeightBold : Style.fontWeightMedium
            color: period.checked ? Style.onPrimaryContainer : Style.onSurfaceVariant
        }

        StateLayer {
            control: period
        }

        FocusRing {
            visible: period.visualFocus
        }
    }

    Timer {
        id: digitBufferTimer
        interval: 1500
        onTriggered: {
            if (!root._minuteMode && !(root._digitBuffer === "0" && !root.is24Hour))
                advanceTimer.restart();
            root._digitBuffer = "";
        }
    }

    Timer {
        id: advanceTimer
        interval: Style.clockSwitchDelay
        onTriggered: root.switchToMinutes()
    }

    Rectangle {
        anchors.fill: parent
        color: Style.withAlpha(Style.backdropColor, Style.scrimAlpha)

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.rejected();
                root.close();
            }
        }
    }

    Rectangle {
        id: card

        width: Math.max(root.dialing ? root.faceSize : 0, digitRow.implicitWidth) + Style.spacingM * 2
        height: cardColumn.implicitHeight + Style.spacingM * 2
        anchors.centerIn: parent
        radius: Style.cornerRadiusXL
        color: Style.cardSurface
        border.width: Style.layerOutlineWidth
        border.color: Style.outlineMedium
        scale: root._opened ? 1 : Style.popupEnterScale

        Behavior on scale {
            DAnim {
                duration: Style.expressiveDurations.expressiveDefaultSpatial
                easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ElevationShadow {
            anchors.fill: parent
            z: -1
            level: Style.elevationLevel3
            fallbackOffset: Style.spacingS
            targetRadius: card.radius
            targetColor: card.color
            shadowEnabled: Style.elevationEnabled
        }

        ColumnLayout {
            id: cardColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.spacingM
            spacing: 0

            StyledText {
                id: titleText

                Layout.fillWidth: true
                Layout.leftMargin: Style.spacingM
                Layout.topMargin: Style.spacingXS
                Layout.bottomMargin: Style.spacingS
                visible: text !== ""
                text: root.title
                font.pixelSize: Style.fontSizeMedium
                font.weight: Style.fontWeightMedium
                color: Style.onSurfaceVariant
            }

            RowLayout {
                id: digitRow
                Layout.alignment: Qt.AlignHCenter
                spacing: 0

                Loader {
                    id: hourEditor

                    active: !root.dialing && (root._opened || root.visible)
                    visible: active
                    sourceComponent: root._inputMode ? hourInput : hourWheel
                }

                TimeDigit {
                    id: hourDigit

                    visible: root.dialing
                    selected: !root._minuteMode
                    number: root.displayHour
                    Accessible.name: I18n.tr("Hour")
                    KeyNavigation.backtab: okButton
                    onPicked: root._minuteMode = false
                }

                StyledText {
                    Layout.preferredWidth: Style.spacingL
                    Layout.fillHeight: true
                    text: ":"
                    elide: Text.ElideNone
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Style.fontSizeDisplayLarge
                    font.weight: Style.fontWeightMedium
                    color: Style.onSurface
                    Accessible.ignored: true
                }

                Loader {
                    id: minuteEditor

                    active: hourEditor.active
                    visible: active
                    sourceComponent: root._inputMode ? minuteInput : minuteWheel
                }

                TimeDigit {
                    id: minuteDigit

                    visible: root.dialing
                    selected: root._minuteMode
                    number: root._minute
                    Accessible.name: I18n.tr("Minute")
                    onPicked: root._minuteMode = true
                }

                ColumnLayout {
                    Layout.leftMargin: Style.spacingS
                    spacing: Style.spacingS
                    visible: !root.is24Hour

                    PeriodButton {
                        id: amItem

                        pm: false
                        other: pmItem
                        text: I18n.tr("AM")
                    }

                    PeriodButton {
                        id: pmItem

                        pm: true
                        other: amItem
                        text: I18n.tr("PM")
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: Style.spacingM
                Layout.topMargin: Style.spacingXS
                visible: text !== ""
                text: root.timeError
                font.pixelSize: Style.fontSizeSmall
                color: Style.error
            }

            Rectangle {
                id: face

                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Style.spacingM
                Layout.preferredWidth: root.faceSize
                Layout.preferredHeight: root.faceSize
                visible: root.dialing
                radius: width / 2
                color: Style.chipSurface

                Behavior on color {
                    enabled: !Style.reduceMotion
                    DColorAnim {
                        duration: Style.expressiveDurations.expressiveEffects
                        easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                    }
                }

                Item {
                    id: hand
                    z: 1
                    x: root.faceSize / 2 - 1
                    y: root.faceSize / 2
                    width: Style.clockHandWidth
                    height: root.handLength
                    transformOrigin: Item.Top
                    rotation: root.handAngle + 180

                    Behavior on rotation {
                        enabled: !root._dragging
                        RotationAnimation {
                            direction: RotationAnimation.Shortest
                            duration: Style.expressiveDurations.expressiveDefaultSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                        }
                    }

                    Behavior on height {
                        enabled: !root._dragging
                        DAnim {
                            duration: Style.expressiveDurations.expressiveDefaultSpatial
                            easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Style.primary
                        radius: width / 2
                    }

                    Rectangle {
                        width: root.numberSize
                        height: root.numberSize
                        radius: width / 2
                        color: Style.primary
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.bottom

                        NumericText {
                            anchors.centerIn: parent
                            visible: root._minuteMode && (root._minute % 5 !== 0)
                            text: root.pad(root._minute)
                            reserveText: "00"
                            font.pixelSize: Style.fontSizeMedium
                            font.weight: Style.fontWeightBold
                            color: Style.onPrimary
                            rotation: -hand.rotation
                        }
                    }
                }

                Rectangle {
                    width: Style.clockCenterSize
                    height: Style.clockCenterSize
                    z: 1
                    radius: width / 2
                    anchors.centerIn: parent
                    color: Style.primary
                }

                Repeater {
                    model: root.is24Hour && !root._minuteMode ? 24 : 12

                    Item {
                        id: mark

                        required property int index
                        readonly property bool innerRing: !root._minuteMode && root.is24Hour && index >= 12
                        readonly property int step: index % 12
                        readonly property int value: {
                            if (root._minuteMode)
                                return step * 5;
                            if (root.is24Hour)
                                return index;
                            return step === 0 ? 12 : step;
                        }
                        readonly property bool selected: value === (root._minuteMode ? root._minute : root.displayHour)
                        readonly property real ringRadius: innerRing ? root.innerRingRadius : root.outerRingRadius
                        readonly property real angle: (step * 30 - 90) * Math.PI / 180
                        readonly property real knobDistance: 2 * ringRadius * Math.sin(Math.abs(((root.handAngle - step * 30) % 360 + 540) % 360 - 180) * Math.PI / 360)
                        readonly property bool underKnob: root._minuteMode && !selected && knobDistance < (root.numberSize + label.implicitWidth) / 2

                        z: selected ? 2 : 0
                        opacity: underKnob ? 0 : 1

                        Behavior on opacity {
                            DAnim {
                                duration: Style.expressiveDurations.expressiveEffects
                                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                            }
                        }

                        width: root.numberSize
                        height: root.numberSize
                        x: root.faceSize / 2 + ringRadius * Math.cos(angle) - width / 2
                        y: root.faceSize / 2 + ringRadius * Math.sin(angle) - height / 2

                        NumericText {
                            id: label
                            anchors.centerIn: parent
                            text: root._minuteMode || root.is24Hour ? root.pad(mark.value) : mark.value
                            reserveText: "00"
                            font.pixelSize: mark.innerRing ? Style.fontSizeSmall : Style.fontSizeMedium
                            font.weight: mark.selected ? Style.fontWeightBold : Style.fontWeightMedium
                            color: mark.selected ? Style.onPrimary : Style.surfaceText
                        }
                    }
                }

                Timer {
                    id: minuteHoldTimer
                    interval: 250
                    onTriggered: {
                        if (!faceArea.pressed || !root._minuteMode)
                            return;
                        faceArea.preciseDrag = true;
                        root.applyPoint(faceArea.lastX, faceArea.lastY, false);
                    }
                }

                MouseArea {
                    id: faceArea
                    property real pressX: 0
                    property real pressY: 0
                    property real lastX: 0
                    property real lastY: 0
                    property bool preciseDrag: false

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => {
                        root._dragging = true;
                        pressX = mouse.x;
                        pressY = mouse.y;
                        lastX = mouse.x;
                        lastY = mouse.y;
                        preciseDrag = false;
                        root.applyPoint(mouse.x, mouse.y, true);
                        if (root._minuteMode)
                            minuteHoldTimer.restart();
                    }
                    onPositionChanged: mouse => {
                        if (!pressed)
                            return;
                        lastX = mouse.x;
                        lastY = mouse.y;
                        if (root._minuteMode && !preciseDrag && Math.hypot(mouse.x - pressX, mouse.y - pressY) >= Qt.styleHints.startDragDistance) {
                            preciseDrag = true;
                            minuteHoldTimer.stop();
                        }
                        root.applyPoint(mouse.x, mouse.y, root._minuteMode && !preciseDrag);
                    }
                    onReleased: {
                        minuteHoldTimer.stop();
                        preciseDrag = false;
                        root._dragging = false;
                        if (root._minuteMode)
                            return;
                        advanceTimer.restart();
                    }
                    onCanceled: {
                        minuteHoldTimer.stop();
                        preciseDrag = false;
                        root._dragging = false;
                    }
                }
            }

            RowLayout {
                id: actionRow
                Layout.fillWidth: true
                Layout.topMargin: root.dialing ? Style.spacingM : Style.spacingS
                spacing: Style.spacingS

                DIconButton {
                    iconName: {
                        if (!root._inputMode)
                            return "keyboard";
                        return root.variant === "scroll" ? "swipe_vertical" : "schedule";
                    }
                    tooltipText: {
                        if (!root._inputMode)
                            return I18n.tr("Switch to text input", "time picker input mode toggle");
                        if (root.variant === "scroll")
                            return I18n.tr("Switch to scrolling", "time picker input mode toggle");
                        return I18n.tr("Switch to clock", "time picker input mode toggle");
                    }
                    Accessible.name: tooltipText
                    onClicked: root.toggleInputMode(visualFocus ? Qt.TabFocusReason : Qt.OtherFocusReason)
                }

                Item {
                    Layout.fillWidth: true
                }

                DButton {
                    text: I18n.tr("Cancel")
                    variant: "text"
                    onClicked: {
                        root.rejected();
                        root.close();
                    }
                }

                DButton {
                    id: okButton

                    text: I18n.tr("OK")
                    KeyNavigation.tab: root.hourField
                    variant: "text"
                    enabled: root.timeValid
                    onClicked: root.confirm()
                }
            }
        }
    }
}
