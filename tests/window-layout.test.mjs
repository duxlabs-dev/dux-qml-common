import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";

const ctx = vm.createContext({});
vm.runInContext(readFileSync(new URL("../DCommon/Common/WindowLayout.js", import.meta.url), "utf8").replace(/^\.pragma.*$/gm, ""), ctx);
const { normalize, fromTitleBar, effective } = ctx;

test("unknown or missing layouts fall back to integrated", () => {
    assert.equal(normalize("handle"), "handle");
    assert.equal(normalize("hidden"), "hidden");
    assert.equal(normalize("titlebar"), "integrated");
    assert.equal(normalize(undefined), "integrated");
});

test("the old title bar toggle maps onto a layout", () => {
    assert.equal(fromTitleBar(true), "integrated");
    assert.equal(fromTitleBar(false), "handle");
});

test("compositor decorations force integrated, our own keep the chosen layout", () => {
    assert.equal(effective("hidden", false), "integrated");
    assert.equal(effective("handle", false), "integrated");
    assert.equal(effective("hidden", true), "hidden");
    assert.equal(effective("bogus", true), "integrated");
});
