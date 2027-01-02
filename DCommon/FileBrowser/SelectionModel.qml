pragma ComponentBehavior: Bound

import QtQuick

QtObject {
    id: root

    property var paths: []
    property string anchorPath: ""
    property string cursorPath: ""
    property bool keyboardCursor: false
    property int previewStart: -1
    property int previewEnd: -1

    property var _base: []

    readonly property int count: paths.length
    readonly property bool empty: paths.length === 0

    readonly property var _set: {
        const set = ({});
        for (const path of paths)
            set[path] = true;
        return set;
    }

    // The user chose. Not for show(), reset() and addAll(), which the app calls by itself.
    signal picked

    function contains(path) {
        return _set[path] === true;
    }

    function showsCursor(path) {
        return keyboardCursor && cursorPath === path && !(paths.length === 1 && _set[path] === true);
    }

    function inPreview(index) {
        return previewStart >= 0 && index >= previewStart && index <= previewEnd;
    }

    function clearPreview() {
        if (previewStart === -1 && previewEnd === -1)
            return;
        previewStart = -1;
        previewEnd = -1;
    }

    function setPreviewRange(model, index, fromIndex) {
        if (!model || index < 0 || index >= model.count || anchorPath === "") {
            clearPreview();
            return;
        }
        const from = fromIndex !== undefined ? fromIndex : indexOf(model, anchorPath);
        if (from < 0) {
            clearPreview();
            return;
        }
        const start = Math.min(from, index);
        const end = Math.max(from, index);
        if (previewStart !== start)
            previewStart = start;
        if (previewEnd !== end)
            previewEnd = end;
    }

    function reset() {
        paths = [];
        anchorPath = "";
        cursorPath = "";
        keyboardCursor = false;
        _base = [];
        clearPreview();
    }

    function show(path) {
        paths = [path];
        anchorPath = path;
        cursorPath = path;
        _base = [];
    }

    function clear() {
        reset();
        picked();
    }

    function select(path) {
        show(path);
        picked();
    }

    function replace(next, cursor) {
        paths = next;
        anchorPath = cursor;
        cursorPath = cursor;
        _base = next.slice();
        picked();
    }

    function toggle(path) {
        paths = contains(path) ? paths.filter(entry => entry !== path) : paths.concat([path]);
        anchorPath = path;
        cursorPath = path;
        _base = paths.slice();
        picked();
    }

    function addAll(added) {
        const seen = ({});
        const fresh = added.filter(path => {
            if (contains(path) || seen[path] === true)
                return false;
            seen[path] = true;
            return true;
        });
        if (fresh.length > 0)
            paths = paths.concat(fresh);
    }

    function selectAll(model) {
        const all = [];
        for (let i = 0; i < model.count; i++)
            all.push(model.get(i).path);
        paths = all;
        _base = [];
        if (all.length > 0 && cursorPath === "")
            cursorPath = all[0];
        picked();
    }

    function invert(model) {
        const kept = [];
        for (let i = 0; i < model.count; i++) {
            const path = model.get(i).path;
            if (!contains(path))
                kept.push(path);
        }
        paths = kept;
        _base = [];
        anchorPath = "";
        cursorPath = kept.length > 0 ? kept[0] : "";
        picked();
    }

    function extendTo(model, index) {
        if (index < 0 || index >= model.count)
            return;
        const target = model.get(index).path;
        const anchor = anchorPath === "" ? target : anchorPath;
        const from = indexOf(model, anchor);
        if (from < 0) {
            select(target);
            return;
        }

        const range = [];
        const inRange = ({});
        for (let i = Math.min(from, index); i <= Math.max(from, index); i++) {
            const path = model.get(i).path;
            range.push(path);
            inRange[path] = true;
        }

        paths = _base.filter(path => inRange[path] !== true).concat(range);
        anchorPath = anchor;
        cursorPath = target;
        picked();
    }

    function indexOf(model, path) {
        for (let i = 0; i < model.count; i++) {
            if (model.get(i).path === path)
                return i;
        }
        return -1;
    }

    function prune(model) {
        if (paths.length === 0)
            return;
        const live = ({});
        for (let i = 0; i < model.count; i++)
            live[model.get(i).path] = true;

        const kept = paths.filter(path => live[path] === true);
        if (kept.length !== paths.length)
            paths = kept;
        _base = _base.filter(path => live[path] === true);
        if (cursorPath !== "" && live[cursorPath] !== true)
            cursorPath = "";
        if (anchorPath !== "" && live[anchorPath] !== true)
            anchorPath = "";
    }
}
