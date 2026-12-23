import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";

const ctx = vm.createContext({ Util: {}, Shape: {} });
vm.runInContext(readFileSync(new URL("../DCommon/Common/settings/SharedSettingsSpec.js", import.meta.url), "utf8").replace(/^\.(pragma|import).*$/gm, ""), ctx);

test("useFahrenheit becomes temperatureUnit in old and versionless files only", () => {
    const cases = [
        [{ configVersion: 53, useFahrenheit: true }, "f"],
        [{ configVersion: 53 }, "c"],
        [{ useFahrenheit: true }, "f"],
        [{ useFahrenheit: false }, "c"],
        [{}, undefined],
        [{ configVersion: 54, useFahrenheit: true }, undefined],
        [{ useFahrenheit: true, temperatureUnit: "auto" }, "auto"]
    ];
    for (const [settings, expected] of cases) {
        const label = JSON.stringify(settings);
        ctx.adoptTemperatureUnit(settings);
        assert.equal(settings.temperatureUnit, expected, label);
    }
});
