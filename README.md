# Toggle Panel

A lightweight VS Code extension that adds a **Toggle Panel** button to the right side of the Status Bar (bottom-right corner).

Clicking the button runs the built-in `workbench.action.togglePanel` command, so the extension does not reimplement any panel visibility logic.

## Features

- Status Bar button using the built-in `layout-panel` Codicon.
- Tooltip: **Toggle Panel**.
- Right-aligned with a configurable priority.
- Visible across workspaces.
- Works with the existing Panel toggle command and respects its state.

## Usage

1. Install or run the extension.
2. Click the layout icon in the bottom-right Status Bar.
3. The Panel is shown or hidden, exactly like **View: Toggle Panel**.

## Settings

| Setting                | Default | Description                                                               |
| ---------------------- | ------- | ------------------------------------------------------------------------- |
| `togglePanel.show`     | `true`  | Show the Toggle Panel button in the Status Bar.                           |
| `togglePanel.priority` | `100`   | Priority of the button. Higher values move it further left from the edge. |

## Development

```bash
npm install
npm run typecheck   # check TypeScript errors
npm run build       # compile to dist/extension.js
npm run watch       # rebuild on changes
```

## Build and install script

`build.sh` handles dependencies, the TypeScript check, the build, VSIX packaging and installation.

```bash
./build.sh                  # install deps if needed, typecheck, build
./build.sh --package        # build + create toggle-panel-0.1.0.vsix
./build.sh --install        # build + create VSIX + install into VS Code
./build.sh --clean --install
./build.sh --help           # show all options
```

Equivalent npm shortcuts:

```bash
npm run package             # create a .vsix file
npm run install:vsix        # build + package + install into VS Code
```

On macOS, you can also **double-click** `build.command` in Finder to build, package and install automatically.

The install step uses the `code` command on your PATH. If VS Code is installed somewhere else, point the script at its CLI:

```bash
VSCODE_CLI="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ./build.sh --install
```

If VS Code uses a named profile (the window title shows something like `toggle-panel — MyMac`), install into that profile:

```bash
./build.sh --install --profile "MyMac"

# or
VSCODE_PROFILE="MyMac" ./build.sh --install
```

After installing, run **Developer: Reload Window** in VS Code to load the extension.

> If VS Code still lists the extension as disabled, it was installed into a different profile. Reinstall with the correct `--profile`, then reload the window. VS Code has no public API to enable a disabled extension; use **Enable** in the Extensions view if needed.

### Run and test with F5

1. Open the `toggle-panel` folder in VS Code.
2. Run `npm install` once.
3. Press `F5` (or **Run and Debug** → **Run Extension**).
4. In the Extension Development Host window, click the `layout-panel` icon in the bottom-right Status Bar and confirm that the Panel opens and closes.
5. Optional: change `togglePanel.show` or `togglePanel.priority` in Settings and confirm the button updates immediately.

The development host launches with `.vscode/launch.json`, which builds the extension first through the `npm: build` task.

## Project structure

```
src/
  extension.ts                 # activate / deactivate
  ui/
    togglePanelButton.ts       # Status Bar item and settings handling
.vscode/                       # F5 launch and build task
esbuild.mjs                    # host bundle build
```

## How it works

- `vscode.window.createStatusBarItem(vscode.StatusBarAlignment.Right, priority)` creates the item.
- `item.command = 'workbench.action.togglePanel'` delegates the click to VS Code's built-in command.
- The item and the configuration listener are registered in `context.subscriptions`, so VS Code disposes them automatically when the extension is deactivated.
- When `togglePanel.show` or `togglePanel.priority` changes, the item is recreated with the new values.
