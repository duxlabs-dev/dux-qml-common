.pragma library

var Intent = {
    activate: "activate",
    select: "select",
    extend: "extend",
    toggle: "toggle"
};

function resolve(entry, multiSelect, singleClickActivates, modifiers) {
    const plain = modifiers === Qt.NoModifier;
    if (!multiSelect)
        return singleClickActivates && plain && entry.isDir ? Intent.activate : Intent.select;
    if (singleClickActivates && plain)
        return Intent.activate;
    if ((modifiers & Qt.ShiftModifier) !== 0)
        return Intent.extend;
    if ((modifiers & Qt.ControlModifier) !== 0)
        return Intent.toggle;
    return Intent.select;
}
