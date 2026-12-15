.pragma library
.import "../MaterialWallpaper.js" as MaterialWallpaper

var SPEC = {
    isLightMode: {
        def: false
    },
    materialWallpapers: {
        def: {},
        coerce: MaterialWallpaper.normalizeStore
    },
    materialWallpaperProfiles: {
        def: {},
        coerce: MaterialWallpaper.normalizeProfiles
    },
    wallpaperPath: {
        def: ""
    },
    perMonitorWallpaper: {
        def: false
    },
    perModeWallpaper: {
        def: false
    },
    monitorWallpapers: {
        def: {}
    },
    monitorWallpaperFillModes: {
        def: {}
    },
    weatherLocation: {
        def: ""
    },
    weatherCoordinates: {
        def: ""
    },
    desktopWidgetInstancePositions: {
        def: {}
    },
    lockScreenAutoPositions: {
        def: {}
    },
    greeterAutoPositions: {
        def: {}
    }
};
