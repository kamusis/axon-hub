<!-- Generated from server/pkg/prompt/command_references/themes.md via `make sync-cli-docs`. Do not edit directly. -->

# Mopheus CLI themes

> Theme commands require Mopheus CLI **2.2.18 or newer**. Check `mop --version` before using them. See [setup.md](setup.md).

Use these commands when a user asks you to design or revise their Mopheus theme. The CLI creates editable source files, packages their assets, and imports the result into the user's personal theme library.

## Create the source directory

```sh
mop theme template harbor-theme
```

The command creates `harbor-theme/manifest.json` and `harbor-theme/README.md`. With no directory argument, it creates `theme-template`. The parent directory must exist. Existing files and directories are preserved.

Read the generated README before editing. Use the user's requested colors and reference images to design a light palette and a dark palette. When artwork is requested, create or adapt a background and preview using the available image tools.

## Manifest and assets

The manifest requires `version`, `id`, `name`, `light`, and `dark`.

| Field | Accepted value |
| --- | --- |
| `version` | Number `1` |
| `id` | Lowercase kebab-case, 1–40 characters |
| `name` | A trimmed name, 1–60 characters |
| `light`, `dark` | Complete palettes using six-digit `#RRGGBB` colors |
| `font` | Optional UI font, one of `default`, `system`, `serif`, or `monospace` |
| `contentFont` | Optional prose font using the same choices. When omitted, prose follows the UI font. Code keeps its default monospace font. |

Each palette requires `background`, `foreground`, `card`, `sidebar`, `accent`, `primary`, `primary-foreground`, `muted-foreground`, `border`, `ring`, and `appearance-wash`. The generated README explains each color's role. Check text contrast in both modes, including secondary text and primary button labels.

Optional image filenames are `background.png`, `background.jpg`, or `background.webp`, and `preview.png`, `preview.jpg`, or `preview.webp`. Include at most one background and one preview, using the exact lowercase names. Each image is limited to 1 MiB. The manifest is limited to 16 KiB. The combined expanded files and compressed ZIP must each fit within 2 MiB plus 16 KiB.

When the user asks for visible workspace artwork, include `background.webp`, `background.png`, or `background.jpg` at the ZIP root. The application draws it behind the main workspace content. Use a separate `preview.*` image for the theme gallery. Compress or resize artwork when needed and keep work content readable over the background.

## Package or import

For a downloadable ZIP, run this command.

```sh
mop theme pack harbor-theme harbor.mopheus-theme.zip
```

The optional output argument defaults to `<directory>.mopheus-theme.zip`. Packing reads only `manifest.json` and the named background and preview files. It excludes the README and unrelated files, rejects symbolic links and duplicate image variants, and preserves an existing output path.

To install the edited directory directly, run this command.

```sh
mop theme import harbor-theme
```

You can also import an existing ZIP with `mop theme import harbor.mopheus-theme.zip`. Import validates and stores the package in the personal theme library. A repeated custom ID updates the existing imported theme. Built-in themes remain available.

When the user asks to install and use the theme, add `--apply` to switch open Web and Desktop workspaces to it.

```sh
mop theme import --apply harbor-theme
```

## Account ownership and completion

For an authenticated human CLI session, personal theme commands use that user's personal library. Within an agent task, `list`, `get`, `export`, `import`, `apply`, and `delete` all use the task's originating user and the existing task authorization. A task must have an attributable originating user to access or update personal themes. Cross-device synchronization preferences remain human-only in Web and Desktop settings. Follow the CLI's authentication or permission error when an account operation is unavailable.

Successful import returns the theme's `id` and `name`. Report that the theme is installed in the user's personal library after this succeeds. With `--apply` (or `mop theme apply <id>`), open Web and Desktop workspaces refresh through the account WebSocket. Later devices follow the new choice when theme synchronization is enabled.

To apply the installed theme, the user opens their workspace avatar menu and selects it in the theme gallery, or asks you to run `mop theme apply <id>`. To import a ZIP manually on Web or Desktop, they choose **Theme → Import theme** and select the package. Light, Dark, and System modes are independent of the selected palette.

Describe the actual completion state in the reply. A generated directory is editable source. A packaged ZIP is ready to download or import. An imported theme is available in the personal library. Confirm the visible selection before reporting that a theme is applied.

## Inspect, switch, export, and remove installed themes

```sh
mop theme list
mop theme get harbor
mop theme apply harbor
mop theme apply warm-sand
mop theme export harbor harbor-edit
mop theme delete harbor
```

List returns all built-in (`source: "builtin"`) and installed custom (`source: "custom"`) themes as JSON so you can discover every theme ID that `apply` accepts; pass `--custom` to show only custom themes. Built-in themes (`source: "builtin"`) support `apply` only and do not support `get`, `export`, or `delete`; to customize a built-in look, start a new custom theme with `mop theme template`. Get returns one custom theme's ID and name as JSON and keeps the theme archive out of terminal output. Apply switches open Web and Desktop workspaces to a built-in theme (`default`, `sea-mist`, `pine`, `warm-sand`) or an installed custom theme and returns `{ "themeId": "..." }` as JSON. Export downloads an installed custom theme and extracts `manifest.json`, optional artwork, and `README.md` into a new directory without overwriting existing paths. To revise an installed theme in a new session, run `mop theme list`, `mop theme export <id> <dir>`, edit `manifest.json`, and run `mop theme import --apply <dir>`. Delete removes a custom personal library entry and asks for confirmation. Add `--yes` when the user has already authorized deleting that theme. The application handles selection recovery when the removed theme was active.
