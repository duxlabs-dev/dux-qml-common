import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";

const ctx = vm.createContext({ Util: {}, Shape: {} });
vm.runInContext(readFileSync(new URL("../DCommon/Common/settings/SharedSettingsSpec.js", import.meta.url), "utf8").replace(/^\.(pragma|import).*$/gm, ""), ctx);

test("useFahrenheit becomes temperatureUnit in old and versionless files only", () => {
    const cases = [
        [{ configVersion: 54, useFahrenheit: true }, "f"],
        [{ configVersion: 54 }, "c"],
        [{ useFahrenheit: true }, "f"],
        [{ useFahrenheit: false }, "c"],
        [{}, undefined],
        [{ configVersion: 55, useFahrenheit: true }, undefined],
        [{ useFahrenheit: true, temperatureUnit: "auto" }, "auto"]
    ];
    for (const [settings, expected] of cases) {
        const label = JSON.stringify(settings);
        ctx.adoptTemperatureUnit(settings);
        assert.equal(settings.temperatureUnit, expected, label);
    }
});

test("a versionless lockDateFormat reaches the date widgets", () => {
    const formats = list => list.filter(inst => inst.widgetType === "lockDate").map(inst => inst.config.customFormat ?? inst.config.format);
    const date = config => [{ widgetType: "lockDate", config }];
    const custom = { format: "custom", customFormat: "dd/MM" };

    const stored = { lockDateFormat: "yyyy-MM-dd", lockScreenWidgetInstances: date({ format: "short" }), greeterWidgetInstances: date(custom) };
    ctx.adoptLockDateFormat(stored);
    assert.deepEqual([...formats(stored.lockScreenWidgetInstances), ...formats(stored.greeterWidgetInstances)], ["yyyy-MM-dd", "dd/MM"]);

    const defaults = { lockDateFormat: "yyyy-MM-dd" };
    ctx.adoptLockDateFormat(defaults);
    assert.deepEqual([...formats(defaults.lockScreenWidgetInstances)], ["yyyy-MM-dd"]);
    assert.equal("greeterWidgetInstances" in defaults, false, "the greeter mirrors the lock widgets while it has no list");

    const current = { configVersion: 55, lockDateFormat: "yyyy-MM-dd" };
    ctx.adoptLockDateFormat(current);
    assert.equal("lockScreenWidgetInstances" in current, false);
});
