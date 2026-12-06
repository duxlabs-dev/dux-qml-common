import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";

const iconUrl = vm.createContext({});
vm.runInContext(readFileSync(new URL("../DCommon/Common/IconUrl.js", import.meta.url), "utf8").replace(/^\.pragma.*$/gm, ""), iconUrl);

test("a plain icon URL gets the revision as its query", () => {
    assert.equal(iconUrl.withRevision("image://icon/folder", 0), "image://icon/folder?rev=0");
    assert.equal(iconUrl.withRevision("image://icon/folder", 3), "image://icon/folder?rev=3");
});

test("the revision joins a query that is already there", () => {
    assert.equal(iconUrl.withRevision("image://icon/no-such?fallback=folder", 3), "image://icon/no-such?fallback=folder&rev=3");
    assert.equal(iconUrl.withRevision("image://icon/tray?path=run/icons", 1), "image://icon/tray?path=run/icons&rev=1");
});

test("a new revision gives a new URL", () => {
    assert.notEqual(iconUrl.withRevision("image://icon/folder", 1), iconUrl.withRevision("image://icon/folder", 2));
});

test("a question mark that belongs to the icon name is left alone", () => {
    assert.equal(iconUrl.withRevision("image://icon//tmp/what?.png", 3), "image://icon//tmp/what?.png");
});

test("only image://icon/ URLs are marked, and never with a fragment", () => {
    assert.equal(iconUrl.withRevision("", 3), "");
    assert.equal(iconUrl.withRevision("file:///usr/share/icons/folder.svg", 3), "file:///usr/share/icons/folder.svg");
    assert.equal(iconUrl.withRevision("qrc:/icons/folder.svg", 3), "qrc:/icons/folder.svg");
    assert.equal(iconUrl.withRevision("image://icon/folder", 3).includes("#"), false);
});

test("Qt scales providers and SVG or PDF paths itself, so only other sources carry the pixel ratio", () => {
    for (const url of ["image://icon/firefox?rev=2", "image://qsimage/tray/1", "file:///usr/share/icons/a/scalable/apps/x.svg", "file:///a/x.svgz?rev=1", "qrc:/logo.svg", "file:///doc.pdf"])
        assert.equal(iconUrl.loadSize(url, 24, 2), 24, url);
    for (const url of ["file:///usr/share/icons/hicolor/48x48/apps/x.png", "file:///a/x.SVG", "data:image/svg+xml;utf8,%3Csvg%3E%3C%2Fsvg%3E", "https://example.org/x.svg.png", ""])
        assert.equal(iconUrl.loadSize(url, 24, 2), 48, url);
    assert.equal(iconUrl.loadSize("file:///x.png", 24, 1.5), 36);
    assert.equal(iconUrl.loadSize("file:///x.png", 24, 0), 24);
});

test("the pool charges what Qt decodes off-window: scalable sources at the application's pixel ratio", () => {
    assert.equal(iconUrl.shelfBytes("image://icon/firefox?rev=2", 24, 2), 48 * 48 * 4);
    assert.equal(iconUrl.shelfBytes("file:///usr/share/icons/a/scalable/apps/x.svg", 24, 1.5), 36 * 36 * 4);
    assert.equal(iconUrl.shelfBytes("file:///usr/share/icons/hicolor/48x48/apps/x.png", 48, 2), 48 * 48 * 4);
    assert.equal(iconUrl.shelfBytes("image://icon/firefox", 24, 0), 24 * 24 * 4);
});

test("one parser reads every app icon value", () => {
    assert.deepEqual({ ...iconUrl.parseIconValue("material:terminal") }, { kind: "material", name: "terminal" });
    assert.deepEqual({ ...iconUrl.parseIconValue("unicode:★") }, { kind: "unicode", text: "★" });
    assert.deepEqual({ ...iconUrl.parseIconValue("svg:/opt/a.svg") }, { kind: "svg", source: "/opt/a.svg", corner: "" });
    assert.deepEqual({ ...iconUrl.parseIconValue("svg+corner:qrc:/a.svg|star") }, { kind: "svg", source: "qrc:/a.svg", corner: "star" });
    assert.deepEqual({ ...iconUrl.parseIconValue("image:image://qsimage/foot/1") }, { kind: "image", source: "image://qsimage/foot/1" });
    assert.deepEqual({ ...iconUrl.parseIconValue("image:~/icons/a.png") }, { kind: "image", source: "~/icons/a.png" });
    for (const value of ["firefox", "/opt/a.png", "~/a.png", "image://icon/firefox", "file:///opt/a.png"])
        assert.deepEqual({ ...iconUrl.parseIconValue(value) }, { kind: "name", name: value }, value);
    assert.equal(iconUrl.parseIconValue("").kind, "");
    assert.equal(iconUrl.needsRenderer("svg+corner:/a.svg|star"), true);
    assert.equal(iconUrl.needsRenderer("unicode:★"), true);
    assert.equal(iconUrl.needsRenderer("image:/a.png"), false);
    assert.equal(iconUrl.needsRenderer("firefox"), false);
});

const cachingImage = readFileSync(new URL("../DCommon/Widgets/CachingImage.qml", import.meta.url), "utf8");

function cachingImageFor(imagePath, cacheRemote = false) {
    const staticImg = {
        source: "",
        sourceSize: undefined,
        loadOriginal() {
            this.source = context._originalSource;
        }
    };
    const context = vm.createContext({
        IconUrl: iconUrl,
        Qt: { size: (width, height) => ({ width, height }) },
        Paths: { stringify: path => path, imagecache: "/cache/imagecache" },
        ImageCacheIndex: { ready: true, has: () => false },
        staticImg,
        imagePath,
        cacheRemote,
        animate: false,
        maxCacheSize: 96,
        _fromCache: false,
        _cacheTarget: "",
        _originalSource: ""
    });
    for (const name of ["hasAnimatedExtension", "djb2Hash", "resolveSource"]) {
        const match = cachingImage.match(new RegExp(`^    function ${name}\\([^)]*\\) \\{\\n[\\s\\S]*?^    \\}`, "m"));
        assert.ok(match, name);
        vm.runInContext(match[0], context);
    }
    context.resolveSource();
    return context;
}

test("an image: renderer value naming a provider or other non-file URL loads it untouched", () => {
    for (const url of ["image://qsimage/foot/1", "qrc:/icons/term.png", "data:image/png;base64,AAAA", "https://example.org/a.png"]) {
        const image = cachingImageFor(iconUrl.parseIconValue("image:" + url).source);
        assert.equal(image.staticImg.source, url, url);
        assert.equal(image._cacheTarget, "", url);
    }
    const file = cachingImageFor("/home/u/a b.png");
    assert.equal(file.staticImg.source, "file:///home/u/a%20b.png");
    assert.match(file._cacheTarget, /^\/cache\/imagecache\/[0-9a-f]{8}@96x96\.png$/);
    assert.match(cachingImageFor("https://example.org/a.png", true)._cacheTarget, /\.jpg$/);
});
