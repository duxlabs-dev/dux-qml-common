.pragma library
.import "./SpecUtil.js" as Util
.import "../Shape.js" as Shape

function lockWidgetDefaults() {
    const common = {
        displayPreferences: ["all"],
        syncPositionAcrossScreens: true
    };
    const entry = (id, widgetType, enabled, config) => ({
                id: id,
                widgetType: widgetType,
                enabled: enabled,
                config: Object.assign({}, common, config)
            });
    const tint = {
        colorMode: "default",
        customColor: "#ffffff"
    };
    return [entry("lock_clock", "desktopClock", true, Object.assign({
            style: "expressive",
            transparency: 0,
            weight: 0,
            twoTone: true,
            showDate: false,
            showDigitalSeconds: false,
            showAnalogNumbers: false,
            showAnalogSeconds: true,
            autoPosition: true
        }, tint)), entry("lock_date", "lockDate", false, Object.assign({
            format: "short"
        }, tint)), entry("lock_auth", "lockAuth", true, {
            style: "expressive",
            profileVisibility: "always",
            passwordVisibility: "always"
        }), entry("lock_notifications", "lockNotifications", true, {
            mode: 2
        }), entry("lock_status", "lockStatus", true, {
            showMediaPlayer: true,
            showWeather: true,
            background: false
        }), entry("lock_power", "lockPower", false, {
            shape: "round"
        })];
}

var DEFAULT_DATE_FORMAT = "ddd d";

// Before settings version 55 a lock screen took its date format from lockDateFormat and a desktop clock from the bar clock's;
// unset, a date widget showed the long format and a clock "ddd, MMM d". Each instance keeps what it showed.
function withDateFormats(instances, format, lockScreen) {
    if (!Array.isArray(instances))
        return instances;
    return instances.map(inst => {
        const config = inst?.config && typeof inst.config === "object" ? inst.config : {};
        if (lockScreen && inst?.widgetType === "lockDate")
            return Object.assign({}, inst, {
                config: Object.assign({}, config, format ? {
                    format: "custom",
                    customFormat: format
                } : {
                    format: config.format ?? "long"
                })
            });
        if (inst?.widgetType === "desktopClock" && (config.showDate ?? !lockScreen) && config.dateFormat === undefined)
            return Object.assign({}, inst, {
                config: Object.assign({}, config, {
                    dateFormat: format || "ddd, MMM d"
                })
            });
        return inst;
    });
}

// Files from before version 56, and hand-written or nix-generated ones without a version, may set useFahrenheit instead.
function adoptTemperatureUnit(settings) {
    if (settings.temperatureUnit !== undefined || settings.configVersion >= 56)
        return;
    if (settings.configVersion === undefined && typeof settings.useFahrenheit !== "boolean")
        return;
    settings.temperatureUnit = settings.useFahrenheit === true ? "f" : "c";
    delete settings.useFahrenheit;
}

// Versionless files are read as current on every load, so lockDateFormat only counts while it is there, and a custom format wins.
// Without a stored list the widgets are the defaults, which still need the format.
function adoptLockDateFormat(settings) {
    if (settings.configVersion !== undefined || !settings.lockDateFormat)
        return;
    const adopt = instances => instances.map(inst => inst?.widgetType === "lockDate" && inst.config?.format === "custom" ? inst : withDateFormats([inst], settings.lockDateFormat, true)[0]);
    settings.lockScreenWidgetInstances = adopt(Array.isArray(settings.lockScreenWidgetInstances) ? settings.lockScreenWidgetInstances : lockWidgetDefaults());
    if (Array.isArray(settings.greeterWidgetInstances))
        settings.greeterWidgetInstances = adopt(settings.greeterWidgetInstances);
    delete settings.lockDateFormat;
}

// QLocale::ImperialUSSystem; Locale is not reachable from a library script.
var IMPERIAL_US = 1;

function fahrenheit(unit, measurementSystem) {
    if (unit === "f" || unit === "c")
        return unit === "f";
    return measurementSystem === IMPERIAL_US;
}

var GREETER_WIDGET_TYPES = ["desktopClock", "lockDate", "lockAuth", "lockStatus", "lockPower", "greeterSession"];

function greeterSessionDefault() {
    return {
        id: "greeter_session",
        widgetType: "greeterSession",
        enabled: true,
        config: {
            displayPreferences: ["all"],
            syncPositionAcrossScreens: true
        }
    };
}

// The greeter shows the lock widgets it can render plus its own session picker.
function greeterWidgetsFromLock(lockInstances, previous) {
    const mirrored = (lockInstances || []).filter(inst => GREETER_WIDGET_TYPES.includes(inst.widgetType)).map(inst => JSON.parse(JSON.stringify(inst)));
    const own = (previous || []).filter(inst => inst.widgetType === "greeterSession").map(inst => JSON.parse(JSON.stringify(inst)));
    return mirrored.concat(own.length ? own : [greeterSessionDefault()]);
}

function greeterWidgetDefaults() {
    return greeterWidgetsFromLock(lockWidgetDefaults(), []);
}

var SPEC = {
    lockScreenWidgetInstances: {
        def: lockWidgetDefaults()
    },
    greeterWidgetInstances: {
        def: greeterWidgetDefaults()
    },
    displayNameMode: {
        def: "system"
    },
    currentThemeName: {
        def: "purple",
        onChange: "applyStoredTheme"
    },
    customThemeFile: {
        def: ""
    },
    registryThemeVariants: {
        def: {}
    },
    radiusStrength: {
        def: 50,
        coerce: Shape.normalizeStrength,
        onChange: "updateCompositorLayout"
    },
    radiusMode: {
        def: "scale",
        onChange: "updateCompositorLayout"
    },
    fixedRadius: {
        def: 16,
        coerce: Shape.normalizeFixedRadius,
        onChange: "updateCompositorLayout"
    },
    focusRingEnabled: {
        def: true
    },
    focusRingWidth: {
        def: 1.5
    },
    focusRingColor: {
        def: "primary"
    },
    clockFormat: {
        def: "auto"
    },
    showSeconds: {
        def: false
    },
    padHours12Hour: {
        def: false
    },
    showAmPm: {
        def: true
    },
    temperatureUnit: {
        def: "auto",
        coerce: value => ["auto", "c", "f"].includes(value) ? value : undefined
    },
    motionDuration: {
        def: 2
    },
    enableRippleEffects: {
        def: true
    },
    popoutElevationEnabled: {
        def: true
    },
    tooltipSurfaceColor: {
        def: "default"
    },
    tooltipSurfaceCustomColor: {
        def: "#6750A4"
    },
    scrollbarsEnabled: {
        def: true
    },
    scrollShadowsEnabled: {
        def: true
    },
    switchStateIcons: {
        def: false
    },
    blurBorderEnabled: {
        def: false
    },
    blurBorderColor: {
        def: "outline"
    },
    blurBorderCustomColor: {
        def: "#ffffff"
    },
    blurBorderOpacity: {
        def: 0.35,
        coerce: Util.percentToUnit
    },
    wallpaperFillMode: {
        def: "Fill"
    },
    wallpaperBackgroundColorMode: {
        def: "black"
    },
    wallpaperBackgroundCustomColor: {
        def: "#000000"
    },
    regionDateFormat: {
        def: ""
    },
    greeterRememberLastSession: {
        def: true
    },
    greeterRememberLastUser: {
        def: true
    },
    greeterEnableFprint: {
        def: false,
        onChange: "markGreeterSyncPending"
    },
    greeterEnableU2f: {
        def: false,
        onChange: "markGreeterSyncPending"
    },
    acMonitorTimeout: {
        def: 0
    },
    acPostLockMonitorTimeout: {
        def: 0
    },
    batteryMonitorTimeout: {
        def: 0
    },
    batteryPostLockMonitorTimeout: {
        def: 0
    },
    useAutoLocation: {
        def: false
    },
    weatherEnabled: {
        def: true
    },
    fontFamily: {
        def: "Google Sans Flex"
    },
    monoFontFamily: {
        def: "Fira Code"
    },
    displayFontFamily: {
        def: "DM Serif Display"
    },
    fontWeight: {
        def: 400
    },
    fontScale: {
        def: 1.0
    },
    textRenderType: {
        def: 0
    },
    textRenderQuality: {
        def: 0
    },
    lockScreenShowPowerActions: {
        def: false
    },
    lockScreenShowProfileImage: {
        def: true
    },
    lockScreenShowWeather: {
        def: true
    },
    lockScreenWallpaperPath: {
        def: ""
    },
    lockScreenWallpaperFillMode: {
        def: ""
    },
    lockScreenFontFamily: {
        def: ""
    },
    powerActionConfirm: {
        def: true
    },
    powerActionHoldDuration: {
        def: 0.5
    },
    powerMenuActions: {
        def: ["reboot", "logout", "poweroff", "lock", "suspend", "restart"]
    },
    powerMenuDefaultAction: {
        def: "logout"
    },
    powerMenuGridLayout: {
        def: false
    }
};
