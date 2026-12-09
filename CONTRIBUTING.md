# Contributing to Catapult

If you're planning a larger change or a new feature, please open an issue first so we can discuss the idea before you spend time implementing it.

## Getting started

### Requirements

- [Git](https://git-scm.com/) version control system (Git built into editors like VS Code or Cursor also works if you already have one installed)
- [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (standard edition, not the .NET version)

### Recommended Godot setup

Catapult is portable and stores its settings, download cache, and installed games next to the running executable. When you run the project from the Godot editor, those files are created in the directory containing your **Godot editor binary**, not inside the repository.

Because of this, a system-wide Godot installation (such as `/usr/bin/godot` or a Flatpak on Linux, or `Program Files` on Windows) is not recommended and may fail because the directory isn't writable. Instead, use a portable setup:

1. Download the standalone Godot binary (linked above) and place it in its own dedicated, writable folder.
2. Fork the repository on GitHub and clone your fork to a separate folder.
3. Launch Godot, click *Import*, and select `project.godot` inside your cloned repository.
4. Press `F5` (or click the Play button in the top-right corner) to run Catapult.

This keeps Catapult's test settings, downloaded files, and game installs contained inside your Godot folder instead of cluttering the repository or running into permission errors.

> [!TIP]
> Optionally, create an empty file named `._sc_` next to the Godot executable to run it in [self-contained mode](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html#self-contained-mode), in which Godot will store all editor settings, caches, and other data in the same folder, so it does not pollute your system and remains isolated from any other Godot install you may have.

### Making changes

- Create a new branch from `master` for your work.
- Keep pull requests focused on a single change or fix where practical.
- Test your changes by running Catapult from the editor before opening a pull request against `master`.

> [!NOTE]
> **On AI use:** This project does not have any specific rules regarding AI, but do not take this as an encouragement to submit unfettered slop. Make effort to stay in the loop on your agent's work and verify that it follows the contributing guidelines, introduces minimal necessary changes, and does not spaghettify the logic or drive up codebase entropy unnecessarily.

## Design priorities

These principles guide most decisions in Catapult and are worth keeping in mind when proposing or implementing changes:

- **Self-containment:** Think hard before introducing external dependencies, such as extra executables, libraries, engine plugins, online data sources, or infrastructure. Catapult ships as a single self-contained executable and aims to stay that way.
- **Simplicity over power:** Prefer implementations that are structurally simple, conceptually straightforward, and future-proof, even if they result in functionality that is not as rich or performant as it could be. Your future self (and other contributors) will be thankful.
- **Low maintenance surface:** When considering a new feature or expansion, think about how much utility it offers relative to the effort needed to implement and, more importantly, maintain it. We all sometimes like adding things of questionable practicality just because they are fun to work on, and that is fine as long as they don't become permanent maintenance burdens.

## Project architecture

### Directory layout

- `scenes/` - UI scenes (`.tscn`): the main window, individual tab scenes, and dialogs.
- `scripts/` - GDScript files: UI controllers, feature managers, autoload singletons, and shared helpers.
- `data/` - JSON files defining supported games, default settings, release sources, modpacks, and soundpacks.
- `text/` - Per-language CSV translation files.
- `themes/`, `icons/`, `images/`, `fonts/` - UI themes, graphics, and bundled fonts.
- `templates/` - Custom Godot release export templates and build profile.
- `doc/` - Project documentation.

### Main shell and tabs

`scenes/Catapult.tscn` (`scripts/catapult.gd`) is the root window. It handles the game selector, the shared log panel at the bottom, UI theming and scaling, and the tab container.

Each tab (`GameTab`, `ModsTab`, `SoundpacksTab`, etc.) is its own instanced subscene. Most tabs pair a `*_ui.gd` controller script on the root node with child manager nodes (like `BackupManager` or `ModManager`) that do the actual work. Dialogs are separate subscenes as well.

### Autoload singletons

App-wide services are registered as autoloads in `project.godot` and can be accessed by name from anywhere:

- `Status` - Posts timestamped, BBCode-formatted messages to the bottom log panel.
- `Settings` - Reads and writes the settings file (with fallback to bundled defaults JSON) and emits `setting_changed` when values change.
- `Paths` - Resolves all launcher, game installation, and `userdata` paths.
- `Geom` - Handles DPI-aware UI scaling and remembers window size and position.
- `FS` - Runs directory operations and archive extraction/zipping on background threads.
- `Downloader` - Downloads files over HTTP with proxy support and progress logging.
- `ThreadedExec` - Wraps `OS.execute()` on a background thread so external commands don't freeze the UI.

## Code and scene conventions

- **Static typing:** Prefer typed variables, function parameters, return types, and typed collections (for example, `Array[Control]`).
- **Declarative wiring:** Build static UI layouts, set initial properties, and connect signals between nodes that already exist in the scene using the Godot editor instead of setting them up in `_ready()`. Use `@export` in the Inspector to pass node references between different parts of a scene, and reserve `.connect()` in code for autoloads or dynamically created nodes.
- **Call down, signal up:** Parent nodes call methods on their children directly; child nodes notify parents by emitting signals rather than calling `get_parent()` or reaching into sibling paths.
- **Keep subscenes self-contained:** Interact with tab and dialog scenes through their root script's public methods and signals rather than reaching into their internal child nodes from outside. Inside a scene, access UI nodes via scene-unique names (`%NodeName`).
- **Localizable text:** Avoid hardcoding user-facing English strings in scenes or scripts. Put new strings in `text/en/*.csv` and reference them by key (or `tr("key")` in code); see [text/TRANSLATING.md](text/TRANSLATING.md) for how translations are structured.
- **Style and naming:** Follow the [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html) and our [Node Naming](doc/dev/node-naming.md) convention for UI nodes.

## Building

Export presets for Linux (`Linux/X11`) and Windows (`Windows Desktop`) are already configured in `export_presets.cfg`. Both embed the `.pck` file (Godot's packed archive of scripts and assets) into the binary so Catapult exports as a single executable.

- **Release builds** use custom, size-optimized export templates stored in `templates/`. These are compiled from Godot source using `templates/custom.py`, which strips out engine subsystems Catapult doesn't use (3D, physics, audio, Vulkan/D3D12, etc.).
- **Debug builds** use Godot's standard export templates, which you can install from *Editor → Manage Export Templates*.

To export locally, open *Project → Export*, select a preset, and click *Export Project*. In the file dialog that opens, uncheck *Export With Debug* to make a release build using the custom templates.

> [!NOTE]
> Changing export paths in the dialog modifies the tracked `export_presets.cfg` file, so be careful not to commit those changes.

For details on what's customized or how to rebuild the templates when upgrading Godot, see [templates/README.md](templates/README.md).

## Useful Godot documentation

If you're new to Godot, these pages cover the concepts used most in Catapult:

- [Step by step](https://docs.godotengine.org/en/stable/getting_started/step_by_step/index.html) - Nodes, scenes, scripts, and signals.
- [Scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html) - Structuring scenes and the "call down, signal up" pattern.
- [Singletons (Autoload)](https://docs.godotengine.org/en/stable/tutorials/scripting/singletons_autoload.html) - How global services like `Status` and `Settings` work.
- [Scene Unique Nodes](https://docs.godotengine.org/en/stable/tutorials/scripting/scene_unique_nodes.html) - Accessing UI nodes with `%Name`.
- [Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html) - Type annotations and typed collections.
- [User interface (UI)](https://docs.godotengine.org/en/stable/tutorials/ui/index.html) - Containers, controls, and themes.
