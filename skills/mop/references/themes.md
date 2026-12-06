# Personal themes

Theme commands require Mopheus CLI **2.2.18 or newer**. Check `mop --version` before using them. [CLI setup and upgrade](setup.md)

## Create and package a theme

1. Run `mop theme template <directory>` to create `manifest.json` and `README.md` in a new directory.
2. Follow the generated README to edit the light and dark palettes. The optional `font` and `contentFont` fields set theme defaults for interface text and prose.
3. Add `background.webp`, `background.png`, or `background.jpg` to show artwork behind workspace content. Add an optional `preview.*` image for the theme gallery. Each image can be up to 1 MiB.
4. Run `mop theme pack <directory> [output.zip]` to create a ZIP for Web or Desktop import. The command packs the manifest and supported images.

## Manage installed themes

Use the profile for the intended deployment. Listing, reading, installing, and deleting themes operate on the personal library. An import from an authenticated agent task uses the task's originating user.

| Command | Result |
| --- | --- |
| `mop theme import <directory-or-zip>` | Installs the theme and returns its ID and name. Importing the same ID updates the existing theme. |
| `mop theme import --apply <directory-or-zip>` | Installs the theme and switches open Web and Desktop workspaces to it. Check `mop theme import --help` for flag availability. |
| `mop theme list` | Lists installed theme IDs and names. |
| `mop theme get <id>` | Shows the installed theme's ID and name. |
| `mop theme delete <id>` | Removes a theme after confirmation. Use `--yes` only when the user already authorized the deletion. |

Each account can install up to 10 custom themes. To select an installed theme manually, open **Theme** under personal settings in Web or Desktop. With sync enabled, devices opened later also follow an installation with `--apply`.
