import QtQuick
import qs.DCommon.Common

// Fades the top of the DListView, DGridView or DFlickable that declares it.
// The content moves under it, to be cut off below the strip that dissolves the top rows once scrolled.
// Rows under the strip take no pointer: Qt hit-tests nothing outside a clip
Item {
    id: root

    required property Flickable view
    readonly property bool cutting: strip.item?.painting ?? false

    signal wheelCanceled

    parent: view
    // A view that clips nothing keeps what it draws past its other edges
    x: view.clip ? 0 : -view.width
    y: cutting ? view.fadeLength : 0
    width: view.clip ? view.width : view.width * 3
    height: (view.clip ? view.height : view.height * 2) - y
    clip: cutting
    // Declared inside the view, it starts out in the content it is about to take
    onParentChanged: {
        if (parent === view)
            view.contentItem.parent = content;
    }

    Item {
        id: content
        x: -root.x
        y: -root.y
        // A Flickable's content item, which holds the view's wheel handler, hit-tests against its parent
        width: root.view.width
        height: root.view.height
    }

    Loader {
        id: strip
        parent: root.view
        z: 1
        active: root.view.fadeEdges && Style.scrollShadowsEnabled && root.view.contentY > root.view.originY
        sourceComponent: DEdgeFade {
            width: root.view.width
            height: root.view.fadeLength
            target: root.view
            inside: true

            // The clip keeps the view's own wheel handler out from under the strip
            WheelHandler {
                enabled: root.cutting && root.view.wheelEnabled
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => root.view.forwardWheel(event)
                onActiveChanged: {
                    if (!active)
                        root.view.forwardWheelEnd();
                }
                // Unloading the strip mid-gesture skips activeChanged; view teardown leaves strip.active true
                Component.onDestruction: {
                    if (active && !strip.active)
                        root.wheelCanceled();
                }
            }
        }
    }
}
