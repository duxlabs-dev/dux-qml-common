pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import "IconUrl.js" as IconUrl

Singleton {
    id: root

    readonly property int budgetBytes: 4 * 1024 * 1024
    property var _idle: ({})
    property var _idleKeys: []
    property int _idleBytes: 0

    Item {
        id: shelf
    }

    Component {
        id: imageComponent

        IconImage {
            required property string poolKey
            required property int poolSize
            property int poolBytes: 0

            anchors.fill: parent
            backer.sourceSize: Qt.size(poolSize, poolSize)
            mipmap: true
            asynchronous: true
            visible: status === Image.Ready
        }
    }

    function acquire(slot, key, source, size) {
        let item = _idle[key];
        if (item) {
            delete _idle[key];
            _idleKeys.splice(_idleKeys.indexOf(key), 1);
            _idleBytes -= item.poolBytes;
        } else {
            item = imageComponent.createObject(shelf, {
                poolKey: key,
                poolSize: size,
                source: source
            });
        }
        item.parent = slot;
        return item;
    }

    function release(item) {
        item.parent = shelf;
        if (_idle[item.poolKey]) {
            item.destroy();
            return;
        }
        item.poolBytes = IconUrl.shelfBytes(String(item.source), item.poolSize, _appPixelRatio());
        _idle[item.poolKey] = item;
        _idleKeys.push(item.poolKey);
        _idleBytes += item.poolBytes;
        while (_idleBytes > budgetBytes && _idleKeys.length > 0) {
            const key = _idleKeys.shift();
            const old = _idle[key];
            delete _idle[key];
            _idleBytes -= old.poolBytes;
            old.destroy();
        }
    }

    function _appPixelRatio() {
        let ratio = 1;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            ratio = Math.max(ratio, screens[i].devicePixelRatio);
        return ratio;
    }
}
