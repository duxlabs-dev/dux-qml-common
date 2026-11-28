import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";

const quickshell = { screens: [] };
const ctx = vm.createContext({ QS: { Quickshell: quickshell }, Qt: { size: (width, height) => ({ width, height }) } });
vm.runInContext(readFileSync(new URL("../DCommon/Common/WindowFit.js", import.meta.url), "utf8").replace(/^\.(pragma|import).*$/gm, ""), ctx);
const { extent, height, minimumSize } = ctx;

const laptop = { width: 1536, height: 864 };
const tiny = { width: 960, height: 540 };
const external = { width: 3840, height: 2160 };

test("size is capped by the parent and the screen, never below the minimum", () => {
    assert.equal(extent(640, 360, 1100, 1536), 640);
    assert.equal(extent(940, 400, 0, 864), 768);
    assert.equal(extent(940, 400, 700, 864), 700);
    assert.equal(extent(940, 400, 300, 864), 400);
    assert.equal(extent(940, 400, 0, 0), 940);
});

test("a child is sized on its parent's screen", () => {
    const child = { parentWindow: { width: 1100, height: 1200, screen: laptop }, screen: external, minimumSize: { width: 500, height: 400 } };
    assert.equal(height(child, 940), 768);
    assert.equal(height(child, 940, external), 768);
});

test("a window without a parent is sized on the screen it opens on", () => {
    const toplevel = { screen: external, minimumSize: { width: -1, height: -1 } };
    assert.equal(height(toplevel, 940), 940);
    assert.equal(height(toplevel, 940, laptop), 768);
});

test("the minimum size shrinks for the smallest screen", () => {
    quickshell.screens = [external, tiny];
    assert.deepEqual({ ...minimumSize({ screen: external }, 460, 560) }, { width: 460, height: 348 });
    assert.deepEqual({ ...minimumSize({ parentWindow: { screen: external }, screen: tiny }, 460, 560) }, { width: 460, height: 560 });
    quickshell.screens = [];
});
