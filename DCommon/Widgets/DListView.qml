import QtQuick
import QtQuick.Controls
import qs.DCommon.Common
import qs.DCommon.Widgets
import "ScrollConstants.js" as Scroll
import "Reveal.js" as Reveal
import "../Common/WheelInput.js" as WheelInput

ListView {
    id: listView

    property real scrollBarTopMargin: 0
    property bool wheelEnabled: true
    property bool showScrollBar: true
    property bool fadeEdges: true
    property real fadeLength: Style.spacingXL
    readonly property real fadeInset: fadeEdges && Style.scrollShadowsEnabled ? fadeLength : 0
    // Space at the view's top that the fade or something drawn over it covers
    property real revealInsetTop: fadeInset

    function revealRange(top, bottom) {
        contentY = Reveal.contentYFor(listView, top, bottom, revealInsetTop);
    }

    function resetScroll() {
        savedY = originY;
        contentY = originY;
    }

    function revealIndex(index) {
        positionViewAtIndex(index, ListView.Contain);
        const item = itemAtIndex(index);
        if (!item)
            return;
        contentY = Reveal.contentYFor(listView, item.y, item.y + item.height, revealInsetTop);
    }
    property real mouseWheelSpeed: Scroll.mouseWheelSpeed
    property Flickable sidewaysTarget: null
    property real savedY: 0
    property bool justChanged: false
    property bool isUserScrolling: false
    property real momentumVelocity: 0
    property bool isMomentumActive: false
    property real friction: Scroll.friction
    readonly property real maximumContentY: Math.max(originY, contentHeight - height + originY)
    // Rows the model just inserted fade in; rows the view creates while scrolling do not
    readonly property bool populating: orphanSweep.running && orphanSweep.frames < 3
    property bool rowFadeEnabled: true
    property bool fadeInitialRows: true
    property int _insertFirst: 0
    property bool _populateInsert: false

    // Called from a delegate's Component.onCompleted. A ViewTransition would park every position the
    // view writes while it runs (QQuickItemViewTransitionableItem::moveTo), so rows fade on their own.
    function fadeIn(row: Item, index: int) {
        if (!rowFadeEnabled || !populating || (!fadeInitialRows && _populateInsert))
            return;
        row.opacity = 0;
        rowFade.createObject(row, {
            "target": row,
            "stagger": Math.min(8, Math.max(0, index - _insertFirst))
        }).start();
    }

    Component {
        id: rowFade

        SequentialAnimation {
            id: fade

            required property Item target
            required property int stagger

            PauseAnimation {
                duration: fade.stagger * Style.motionMs(15)
            }

            DAnim {
                target: fade.target
                property: "opacity"
                from: 0
                to: 1
                duration: Style.expressiveDurations.expressiveEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }

            onStopped: destroy()
        }
    }

    property bool highlightSelection: false
    property bool animateSelection: true
    property bool _selectionMotionReady: false

    highlightFollowsCurrentItem: !highlightSelection
    highlight: highlightSelection ? selectionHighlight : null
    onHighlightSelectionChanged: {
        _selectionMotionReady = false;
        if (highlightSelection)
            selectionReady.restart();
    }

    Timer {
        id: selectionReady
        interval: 0
        onTriggered: listView._selectionMotionReady = true
    }

    Component {
        id: selectionHighlight
        // the frame slides between rows; the highlight inside follows a pressed row's draw-in through its margins
        Item {
            id: highlightFrame
            readonly property Item row: listView.currentItem
            readonly property bool animate: listView.animateSelection && listView._selectionMotionReady && !(row?.down ?? false)
            visible: row !== null
            x: row?.x ?? 0
            y: row?.y ?? 0
            width: row?.width ?? 0
            height: row?.height ?? 0

            Behavior on x {
                enabled: highlightFrame.parent && highlightFrame.parent.visible && highlightFrame.animate && !Style.reduceMotion
                NumberAnimation {
                    duration: Style.expressiveDurations.expressiveFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
                }
            }
            Behavior on y {
                enabled: highlightFrame.parent && highlightFrame.parent.visible && highlightFrame.animate && !Style.reduceMotion
                NumberAnimation {
                    duration: Style.expressiveDurations.expressiveFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
                }
            }

            DListHighlight {
                readonly property Item row: highlightFrame.row
                animate: false
                anchors.fill: parent
                anchors.leftMargin: row?.leftInset ?? 0
                anchors.rightMargin: row?.rightInset ?? 0
                anchors.topMargin: row?.topInset ?? 0
                anchors.bottomMargin: row?.bottomInset ?? 0
                topLeftRadius: row?.topLeftRadius ?? radius
                topRightRadius: row?.topRightRadius ?? radius
                bottomLeftRadius: row?.bottomLeftRadius ?? radius
                bottomRightRadius: row?.bottomRightRadius ?? radius
            }
        }
    }

    flickDeceleration: Scroll.flickDeceleration
    maximumFlickVelocity: Scroll.maximumFlickVelocity
    boundsBehavior: Flickable.StopAtBounds
    boundsMovement: Flickable.FollowBoundsBehavior
    pressDelay: 0
    flickableDirection: Flickable.VerticalFlick

    // A released delegate keeps painting at its old spot until deleteLater runs; Qt marks it with index -1.
    // itemAtIndex is not a safe test: the view only remaps it at its window's next polish.
    Connections {
        target: listView.model?.objectName !== undefined ? listView.model : null
        ignoreUnknownSignals: true
        function onRowsInserted(parent, first, last) {
            listView._insertFirst = first;
            listView._populateInsert = last - first + 1 >= (listView.model.rowCount?.() ?? listView.count);
            orphanSweep.arm();
        }
        function onDataChanged() {
            orphanSweep.arm();
        }
        function onRowsRemoved() {
            orphanSweep.arm();
        }
        function onRowsMoved() {
            orphanSweep.arm();
        }
        function onModelReset() {
            listView._populateInsert = true;
            orphanSweep.arm();
        }
    }

    FrameAnimation {
        id: orphanSweep

        property int frames: 0
        property bool originUnchecked: false

        function arm() {
            originUnchecked = true;
            frames = 0;
            running = true;
        }

        onTriggered: {
            frames++;
            // A removed row's index is -1 a frame before its remove transition starts.
            if (listView.remove?.enabled && (frames < 3 || listView.remove.running))
                return;
            for (const c of listView.contentItem.children) {
                if (c?.index < 0 && c.visible)
                    c.visible = false;
            }
            if (frames >= 3)
                running = false;
        }
    }

    // Qt can move the origin during layout without emitting originYChanged.
    // afterAnimating comes after layout and before painting.
    Connections {
        target: orphanSweep.originUnchecked ? listView.Window.window : null
        function onAfterAnimating() {
            orphanSweep.originUnchecked = false;
            listView.followOrigin();
        }
    }

    onMovementStarted: {
        isUserScrolling = true;
        vbar._scrollBarActive = true;
        vbar.hideTimer.stop();
    }
    onMovementEnded: {
        isUserScrolling = false;
        vbar.hideTimer.restart();
    }

    onContentYChanged: {
        if (!justChanged && isUserScrolling) {
            savedY = contentY;
        }
        justChanged = false;
    }

    property real _lastOriginY: 0

    // A header that grows after the first layout extends upward past the viewport; a view resting at the top follows the new origin.
    onOriginYChanged: followOrigin()

    function followOrigin() {
        if (originY === _lastOriginY)
            return;
        const wasAtTop = contentY <= _lastOriginY + 0.5;
        _lastOriginY = originY;
        if (!wasAtTop || isUserScrolling || isMomentumActive)
            return;
        contentY = originY;
        savedY = originY;
    }

    function forwardWheel(event) {
        if (!wheelEnabled)
            return;
        wheelHandler.handleWheel(event);
    }

    function scrollSideways(event) {
        const room = sidewaysTarget ? sidewaysTarget.contentWidth - sidewaysTarget.width : 0;
        if (room <= 0)
            return false;
        sidewaysTarget.contentX = Math.max(0, Math.min(room, sidewaysTarget.contentX - WheelInput.sidewaysDelta(event, mouseWheelSpeed)));
        return true;
    }

    function forwardWheelEnd() {
        wheelHandler.release();
    }

    function stopMomentum() {
        cancelFlick();
        momentumAnim.running = false;
        isMomentumActive = false;
        momentumVelocity = 0;
        wheelHandler.momentum = 0;
        wheelHandler.velocitySamples = [];
    }

    onModelChanged: {
        _selectionMotionReady = false;
        if (highlightSelection)
            selectionReady.restart();
        justChanged = true;
        contentY = savedY;
    }

    WheelHandler {
        id: wheelHandler
        enabled: listView.wheelEnabled
        property real touchpadSpeed: Scroll.touchpadSpeed
        property real lastWheelTime: 0
        property real momentum: 0
        property var velocitySamples: []
        property bool sessionUsedMouseWheel: false

        function startMomentum() {
            isMomentumActive = true;
            momentumAnim.running = true;
        }

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        onWheel: event => handleWheel(event)

        function handleWheel(event) {
            if (WheelInput.isHorizontal(event) && listView.scrollSideways(event)) {
                event.accepted = true;
                return;
            }
            isUserScrolling = true;
            vbar._scrollBarActive = true;
            vbar.hideTimer.restart();

            const currentTime = Date.now();
            const timeDelta = currentTime - lastWheelTime;
            lastWheelTime = currentTime;

            const kind = WheelInput.verticalKind(event);
            const deltaY = event.angleDelta.y;

            if (kind === WheelInput.Kind.wheel) {
                sessionUsedMouseWheel = true;
                momentumAnim.running = false;
                isMomentumActive = false;
                velocitySamples = [];
                momentum = 0;
                momentumVelocity = 0;

                const lines = Math.round(Math.abs(deltaY) / 120);
                const scrollAmount = (deltaY > 0 ? -lines : lines) * mouseWheelSpeed;
                let newY = listView.contentY + scrollAmount;
                const maxY = listView.maximumContentY;
                newY = Math.max(listView.originY, Math.min(maxY, newY));

                if (listView.flicking) {
                    listView.cancelFlick();
                }

                listView.contentY = newY;
                savedY = newY;
            } else if (kind === WheelInput.Kind.highResWheel) {
                sessionUsedMouseWheel = true;
                momentumAnim.running = false;
                isMomentumActive = false;
                velocitySamples = [];
                momentum = 0;
                momentumVelocity = 0;

                let delta = deltaY / 8 * touchpadSpeed;
                let newY = listView.contentY - delta;
                const maxY = listView.maximumContentY;
                newY = Math.max(listView.originY, Math.min(maxY, newY));

                if (listView.flicking) {
                    listView.cancelFlick();
                }

                listView.contentY = newY;
                savedY = newY;
            } else if (kind === WheelInput.Kind.touchpad) {
                sessionUsedMouseWheel = false;
                momentumAnim.running = false;
                isMomentumActive = false;

                let delta = event.pixelDelta.y * touchpadSpeed;

                velocitySamples.push({
                    "delta": delta,
                    "time": currentTime
                });
                velocitySamples = velocitySamples.filter(s => currentTime - s.time < Scroll.velocitySampleWindowMs);
                momentumVelocity = WheelInput.flingVelocity(velocitySamples, currentTime, Scroll.velocitySampleWindowMs, Scroll.maxMomentumVelocity);

                if (timeDelta < Scroll.momentumTimeThreshold) {
                    momentum = momentum * Scroll.momentumRetention + delta * Scroll.momentumDeltaFactor;
                    delta += momentum;
                } else {
                    momentum = 0;
                }

                let newY = listView.contentY - delta;
                const maxY = listView.maximumContentY;
                newY = Math.max(listView.originY, Math.min(maxY, newY));

                if (listView.flicking) {
                    listView.cancelFlick();
                }

                listView.contentY = newY;
                savedY = newY;
            }

            event.accepted = true;
        }

        onActiveChanged: {
            if (!active)
                release();
        }

        function release(allowMomentum = true) {
            isUserScrolling = false;
            if (allowMomentum && !sessionUsedMouseWheel) {
                momentumVelocity = WheelInput.flingVelocity(velocitySamples, Date.now(), Scroll.velocitySampleWindowMs, Scroll.maxMomentumVelocity);
                if (Math.abs(momentumVelocity) >= Scroll.minMomentumVelocity) {
                    startMomentum();
                    return;
                }
            }
            velocitySamples = [];
            momentumVelocity = 0;
        }
    }

    FrameAnimation {
        id: momentumAnim
        running: false

        onTriggered: {
            const dt = frameTime;
            const newY = contentY - momentumVelocity * dt;
            const maxY = listView.maximumContentY;
            const minY = originY;

            if (newY < minY || newY > maxY) {
                contentY = newY < minY ? minY : maxY;
                savedY = contentY;
                running = false;
                isMomentumActive = false;
                momentumVelocity = 0;
                return;
            }

            contentY = newY;
            savedY = newY;
            momentumVelocity *= Math.pow(friction, dt / 0.016);

            if (Math.abs(momentumVelocity) < Scroll.momentumStopThreshold) {
                running = false;
                isMomentumActive = false;
                momentumVelocity = 0;
            }
        }
    }

    DTopFade {
        view: listView
        onWheelCanceled: wheelHandler.release(false)
    }

    ScrollBar.vertical: DScrollbar {
        id: vbar
        z: 2
        targetFlickable: listView
        allowed: listView.showScrollBar
        topMargin: listView.scrollBarTopMargin
    }
}
