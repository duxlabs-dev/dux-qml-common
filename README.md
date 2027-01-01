# dux-qml-common

![The Dux widget gallery showing button sizes, shapes and variants](docs/screenshots/qml-common.png)

Common QML assets for Dux Shell and Dux Labs apps

The file picker in DMS and the browser in Dux Files share most of their code. Same goes for the keyboard on the lock screen and in the greeter. If you fix something here, check both places.

The repo doubles as a widget gallery. You can work on a control without starting the whole desktop.

## Install

### Dependencies

To run the gallery, install DMS with dux-qt-runtime. To use the widgets in your own app, add the submodule alongside your `quickshell` directory.

```sh
git submodule add https://github.com/duxlabs-dev/dux-qml-common.git
ln -s ../dux-qml-common/DCommon quickshell/DCommon
```

If you're embedding QML with `go:embed`, follow the link when you copy the tree into the build directory.

## Usage

From the root of this repo, run `dms qs -p .`. In your app, import the widgets under `qs.DCommon`.

```qml
import QtQuick
import qs.DCommon.Widgets

DButton {
    text: "Save"
    iconName: "save"
    onClicked: console.log("Save clicked")
}
```

## The contract

The app supplies its theme and services at startup. See [shell.qml](shell.qml) for the wiring. [Common](Common) and [Services](Services) contain the stubs the gallery uses. Add new properties there too.

Menus grow out of the edge they open from. An app whose theme sets `menuGrow` to false gets menus that only fade in.

[Widgets](DCommon/Widgets) · [File browser](DCommon/FileBrowser) · [Settings](DCommon/Settings) · [Session](DCommon/Session) · [Shape guidelines](SHAPES.md)

## Credits

Google Sans Flex is bundled under the [SIL Open Font License](DCommon/assets/fonts/google-sans-flex/OFL.txt). The paths in `DMaterialShape` come from AndroidX MaterialShapes.

## Contributing

Questions about a widget? [Open an issue here](https://github.com/duxlabs-dev/dux-qml-common/issues) with the name of the app you saw it in. PRs are welcome. Run `node tests/run.mjs` and show the change in the gallery.

## License

[MIT](LICENSE) · Copyright © 2025–2027 Dux Labs
