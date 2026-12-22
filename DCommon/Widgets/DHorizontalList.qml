import QtQuick
import QtQuick.Controls
import qs.DCommon.Widgets
import "../Common/WheelInput.js" as WheelInput
import "ScrollConstants.js" as Scroll

// A horizontal list for rows inside a vertical scroller (carousels, shelves). Sideways wheel and Shift+wheel scroll
// the row; vertical wheel goes on to the nearest scrolling ancestor (a DFlickable, DListView or DGridView).
ListView {
    id: root

    property real mouseWheelSpeed: Scroll.mouseWheelSpeed
    // the wheel moved the row
    signal userScrolled

    readonly property string forwardName: "forwardWheel"

    function wheelTarget() {
        for (let item = parent; item; item = item.parent) {
            if (typeof item[forwardName] === "function")
                return item;
        }
        return null;
    }

    orientation: ListView.Horizontal
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    reuseItems: true

    WheelHandler {
        id: wheel
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property var forwardedTo: null

        onWheel: event => {
            if (!WheelInput.isHorizontal(event)) {
                const target = root.wheelTarget();
                if (target) {
                    target[root.forwardName](event);
                    forwardedTo = target;
                }
                event.accepted = true;
                return;
            }
            const delta = WheelInput.sidewaysDelta(event, root.mouseWheelSpeed);
            const maxX = Math.max(root.originX, root.contentWidth - root.width + root.originX);
            root.userScrolled();
            root.contentX = Math.max(root.originX, Math.min(maxX, root.contentX - delta));
            event.accepted = true;
        }

        onActiveChanged: {
            if (active || !forwardedTo)
                return;
            forwardedTo[root.forwardName + "End"]?.();
            forwardedTo = null;
        }
    }

    ScrollBar.horizontal: DHorizontalScrollbar {
        targetFlickable: root
    }
}
