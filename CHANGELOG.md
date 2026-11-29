# Changelog

Kept in the shape of [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versioned by [semver](https://semver.org/spec/v2.0.0.html)

## [Unreleased]

### Added

- [`dist/ddlc-dokis.css`](dist/ddlc-dokis.css), the club on a page: the four girls in a calm and an excited frame, the profile as `--ddlc-sticker-*` custom properties, and the walk, the hop a girl takes by herself and the hop the pointer asks for. A hop rises 42px in 150ms, drops in 360ms and comes off the ground twice, each bounce smaller than the one before, which is how a ball bounces. The frames are embedded, so the sheet is one file a page links and an Obsidian snippet drops in a folder, and one profile writes it together with the Qt Quick file below
- [`dist/ddlc-dokis.js`](dist/ddlc-dokis.js): `mountDokis()` fills a `[data-ddlc-dokis]` container with the four girls, scatters their own hops across the round and holds a hop to its end after the pointer leaves. A page without the script writes the four girls out by hand and still gets the walk and the idle hops
- [`dist/ddlc-dokis.qml`](dist/ddlc-dokis.qml): the same canvas and the shape of a hop for Qt Quick, as properties a QML surface binds to: the rise, the drop and the two bounces with the time of each arc
- the eight frames under [`assets/stickers/`](assets/stickers), the calm and the excited pose of each girl, which the login screen and the Obsidian theme now take from here
- `lib.dokis` for the four of them, and [`docs/dokis-demo.html`](docs/dokis-demo.html) with both forms of the markup on the kit's paper
- a check that the two generated outputs agree: the Qt Quick numbers against the sheet's custom properties, the bounces and keyframe moments against the profile, and all eight frames as PNGs

## [3.6.2] - 2026-11-21

### Changed

- `.sound-mark` draws its note on the 8x8 grid the theme glyphs use, as whole pixels of the note and of the strike that marks the off state, instead of a stroke drawing at 24 units

## [3.6.1] - 2026-11-20

### Changed

- `.sound-mark` draws a beamed note instead of a speaker: the note is what a page's audio control shows, `data-state="off"` strikes that same note through

## [3.6.0] - 2026-11-20

### Added

- `.copy-button`, a copy control whose visible face is an icon and whose label stays in the accessibility tree, and `.sr-only`, the utility that keeps that label for a screen reader. Both come from `base.css`, so the web kit and the report sheet carry them alike
- `.sound-mark`, the speaker of a control that turns a page's own audio on and off, as a mask that takes the colour of its button: `data-state="off"` strikes it through, `data-state="unavailable"` fades it
- a deck theme in `dist/slidev/`, and `lib.slidev` for it: a [Slidev](https://sli.dev) theme directory that a `slides.md` points `theme:` at. It lays a slide on the dot paper with the prose face, draws a heading at Black under an accent rule, a list marker as a sticker, a quote as the game's own pop-up, a table in a rounded frame, a picture taped to the paper, the page number as a tilted sticker of the note colour and a progress bar under it. The code block is the kitty window of the report on both schemas, so one Shiki theme, taken from the syntax table's dark column, colours it; the faces travel inside the theme, so an export looks the same on a machine holding neither. Two calls decide what the number shows: it stays off the opening slide, the closing one and a slide with one number
- `docs/slidev-demo.md`, the deck the theme is built with, and its renders in `docs/`
- `.ddlc-snap`, a photograph taped to the page, in `ddlc-ui.css` and `ddlc-report.css` alike: a picture on a paper mount in a thin frame, a strip of clear tape over its top edge, a hard offset shadow and, with `.ddlc-snap-left` or `.ddlc-snap-right`, a slight tilt, the caption under a rule inside the mount. The picture keeps its own shape at any width, and a reader who asks for less motion gets straight edges. Both stylesheets carry the same block, so a page that vendors one of them gets the component of the other unchanged

### Fixed

- the report's pop-up title is set in the heading face, as a heading is: Doki where it is installed and Mya Nunito Black otherwise, or Mya Nunito Black with `data-ddlc-heading="plain"`. It inherited the prose face, so it drew in Medium- inline code in the report's pop-up stands on a new role, `popup-code`: `dot` on paper and, on ink, `dot` mixed with a third of the ink, so it stays a pale ground in both variants. It took the page's code ground, which is dark on ink, so the ink text inside the pop-up was unreadable there

## [3.5.0] - 2026-10-25

### Added

- every release carries the files of its `dist/`, so a theme, a font or the polka-dot pictures are one download from the release page
- Mya Nunito in `dist/`, under the OFL in `MyaNunito-LICENSE.txt` with the notices of Nunito, Noto Sans and Noto Sans Math (`lib.mya-nunito`): Nunito with the Greek, arrows, operators, blackboard letters, super and subscripts, the raised letters of an index such as ʲ and similar symbols it lacks, from Noto Sans and Noto Sans Math, scaled to Nunito's x-height. It is one variable font per style on Nunito's whole weight axis, and every added glyph follows the weight, Noto Sans Math included, as far as the openings and notches between its strokes allow, keeping its sidebearings at every weight, as Nunito's own mathematical signs do. The added letters end their strokes round, straight and curved alike, as Nunito's do, and the signs keep their points. In the italic, a Greek letter Nunito lacks is its mathematical italic from Noto Sans Math, so a formula's Greek slants with its Latin and φ keeps its loop apart from ϕ. It comes as `MyaNunito.woff2` and `MyaNunito-Italic.woff2` for a page and as variable TTF for a system; static Regular, Medium, Bold and Black TTF in both styles, for matplotlib, are a family of their own, Mya Nunito Static
- `generate.sh --mya-nunito DIR`, or `$DDLC_MYA_NUNITO`, copies a Mya Nunito merged earlier instead of merging it again, which takes minutes. Without it, the run merges the font as before
- `data-ddlc-heading="plain"` on `<html>` sets a heading of `ddlc-ui.css` and `ddlc-report.css` in Mya Nunito instead of Doki; without it, a heading is Doki where it is installed, as before

### Changed

- **the report's prose face is Mya Nunito**: `ddlc-report.css` expects `MyaNunito.woff2` and `MyaNunito-Italic.woff2` beside it instead of `Nunito.woff2` and `Nunito-Italic.woff2`. A page that carries only the old files draws in an installed Nunito or the system face. `Nunito.woff2` and `Nunito-Italic.woff2` stay in `dist/` and in `lib.nunito`
- the prose and heading stacks of the stylesheets, the letters and Super Productivity name Mya Nunito first and Nunito after it
- matplotlib draws in Mya Nunito Static, Regular with a Bold, where it is installed, instead of Nunito's thin default weight, and sets a formula in the same face, with STIX Sans for what the face lacks
- the report sets `font-synthesis-weight: none`, so the browser never emboldens a face that has one weight, as the DDLC Obsidian theme already does

## [3.4.2] - 2026-10-13

### Fixed

- Super Productivity: a planner day's empty note and add button are slim pills; they took the height of a task row and a Material button's minimum width. The add button stands a little apart from the tasks above it

## [3.4.1] - 2026-10-13

### Fixed

- Super Productivity over a background image: the side menu and the vertical action bar are opaque instead of translucent, paper on the light side; the task's side panel has a ground of its own, the page's colour faded as a done task is, with the task's title on an opaque strip; a repeating task the planner projects into a future day takes a done task's colour; the task open in that panel is an opaque colour; the buttons the pointer brings up on a done task take its colour instead of white; and the day's totals stand on a pill of the page's colour
- Super Productivity over a background image: the page's header is a bar of the page's colour, while a banner below it stays a window over the picture, and so are a task section's title row, the buttons on the task list, the empty list's note, and the settings page's search field, tab row and tab title, so the picture no longer runs through their words
- Super Productivity over a background image: a planner day's title and load are a row of the page's colour and its empty note and add button are pills; in the schedule the date arrows and the week's title are pills, the hour labels stand on the page's colour, and the grid's scroll track is no longer clear
- Super Productivity: a line separates subtasks again, in the theme's line colour and fainter under a done one; the app laid the task's box over its separator. A done subtask under a done parent takes the parent's colour instead of doubling it
- Super Productivity in the desktop app with its own title bar: the vertical action bar reaches the top of the window, where the background image showed in a gap above it

### Changed

- Super Productivity: on the light side a done task takes the page's colour instead of a grey mauve, the task open in the side panel takes the panel's colour, and the active menu item is the theme's pink instead of a tint of the project's colour; the veil the app lays over a background image is the page's colour instead of plain white or black

## [3.4.0] - 2026-10-13

### Added

- the polka-dot paper's drift: `--ddlc-polka-period` and `polka.period` in `ddlc-roles.json`, the seconds the paper takes to move one tile toward the bottom right
- the polka-dot paper as a looping GIF per variant, drawn in the `ground` and `dots` roles: a tile that repeats, at one and two device pixels per CSS pixel, and a whole 1920x1080 screen for a surface that stretches its picture to cover (`lib.polka`). The screen comes as a lossless WebP too, a fraction of the GIF's size, because Super Productivity takes no background image over five megabytes from a file
- a Super Productivity theme, `ddlc-super-productivity.css`, both variants in one file to upload in the app (`lib.super-productivity`). A task is an opaque card over a project's background image, a done one has its own colour and a light fade that the pointer lifts, a banner is the "Just Monika." pop-up with its icon as a sticker and its buttons lettered like the pop-up's OK, and a notice is a small kitty window

## [3.3.0] - 2026-10-11

### Changed

- The Nix flake no longer exposes `x86_64-darwin` because nixpkgs unstable dropped support for it; `aarch64-darwin` remains available

## [3.2.0] - 2026-10-10

### Added

- the game menu's polka-dot paper: the role `--ddlc-dots` for its dots on the ground, and the sizes `--ddlc-polka-tile` and `--ddlc-polka-dot`
- `dist/ddlc-roles.json` for a theme without CSS: every role as a hex per variant, `#RRGGBBAA` where it is translucent, and the paper's grid (`lib.roles`)

## [3.1.0] - 2026-10-09

### Added

- kind roles that colour a note by its kind, as an Obsidian callout type does: `--ddlc-kind-note`, `-summary`, `-tip`, `-success`, `-warning`, `-danger`, `-example`, `-quote` and `-experiment`, each in its own hue
- Nunito in `dist/` as `Nunito.woff2` and `Nunito-Italic.woff2`, every script and weight, with its licence (`lib.nunito`)
- the faces `--ddlc-font-heading` and a `heading` face in the letter styles
- Departure Mono with the Nerd Fonts icons in `dist/` as `DepartureMonoNerdFontMono-Regular.woff2`, with the font's licence and the icon sets' licences beside it (`lib.nerd`)

### Changed

- the weekly lock bump renders `dist/` again from the new inputs and lands both together, so a new palette, fonttools or Nerd Fonts archive reaches `dist/` without a hand. A colour that moved upstream now lands this way too, and `palette-drift.yml`, which opened a pull request for it, is removed
- a link takes the new roles `--ddlc-link` and `--ddlc-link-live`: on ink it is blush and turns paper under the pointer, brighter than the accent's pink was; on paper it stays plum
- **the prose face is Nunito**, Medium in the report with bold in Black, instead of Doki. The report stylesheet now expects `Nunito.woff2` and `Nunito-Italic.woff2` beside it. A heading is Doki where it is installed and Nunito Black otherwise; Doki is personal-use only and not shipped
- a letter falls back from Nunito to the reader's system face, Segoe UI, Roboto or Helvetica, instead of Georgia
- matplotlib draws in Nunito instead of its default DejaVu Sans. It cannot pick a weight from a variable font, so the text is Nunito's thin default weight, and a chart's title is no longer bold
- the web kit keeps the brand's mark and the gaps in the bar on a phone; it no longer hides them under 480 px
- the web kit draws a checkbox itself, as a square frame with the switch's knob in it when it is on, instead of the browser's rounded box in the accent colour
- the report's "Just Monika." pop-up centres a list or a table as one block with its own left edge inside, so a list's markers stand in one column, and keeps a code block's left edge

## [3.0.0] - 2026-10-08

### Added

- `ddlc-ui.css`, a web kit drawn on the Departure Mono grid: the bar, a three-column layout of tools, stage and readouts, cards, buttons, switches, fields, meters, dialogs and a toast, both variants in one file (`lib.ui`)
- `ddlc-theme.js`, a theme button that cycles system, light and dark, and `ddlc-cloud.js`, the pointer's dithered cloud with a colour reader and the dithering for a canvas (`lib.js.theme`, `lib.js.cloud`)
- Departure Mono 1.500 in `dist/`, beside the kit that reads it (`lib.font`)
- `ddlc-mail.json`, the light colours, the faces and ready `style` values for an HTML letter, which cannot use `var()` (`lib.mail`)
- `ddlc-tokens.css`, the roles alone for a theme with its own palette and selectors (`lib.tokens`)
- `ddlc-syntax.json`, one table of syntax colours per variant for every editor theme (`lib.syntax`)
- a flake template, `nix flake init -t github:rokokol/ddlc-themes#app`, with the bar, the three columns and the cards
- `docs/ui-demo.html`, every class of the kit on one page

### Changed

- **Breaking:** the report stylesheet's roles are renamed and recomputed from the shared role table. `--ddlc-ink` is now `--ddlc-text`, `--ddlc-divider` is `--ddlc-line`, and `--ddlc-inform-ground` and `--ddlc-inform-border` are `--ddlc-popup-ground` and `--ddlc-popup-frame`. A role no longer takes the name of a palette colour, so the stylesheet no longer repaints `--ddlc-ink` when `palette.css` is linked beside it
- **Breaking:** the report stylesheet's tokens are no longer hex literals but `light-dark()` over the palette. A letter that parsed them reads `ddlc-mail.json` instead
- the report stylesheet: muted text is 55% ink over the jacket on paper and 75% jacket over the paper on ink, so it reads at 6.7:1 rather than 2.55:1 on paper
- the report stylesheet: prose sets in Doki, a code block is a dark kitty window with a prompt and its `data-lang` in a title bar, `.ddlc-inform` is the "Just Monika." pop-up with an optional `.ddlc-inform-title`, and a quote is a note taped onto the page
- opencode: the syntax and markdown colours come from the shared syntax table. Variables, operators and punctuation take the text colour, and in light comments and quotes are the muted mix and types are `rule`

## [2.1.0] - 2026-09-29

### Changed

- kitty light: the cursor, links, the active border and the active tab are `plum`, the colour of the site's links and download button; the dark variant is unchanged

### Fixed

- kitty light: bright black (`color8`) is `jacket`, not `natsuki`, so shell suggestions and dimmed output no longer vanish on paper
- Claude Code: Clawd's eyes take the terminal background (`paper` in light, `ink` in dark), so they no longer show as a framed pale block on the light theme
- Claude Code light: the changed-word highlight in a diff is now the light `monikaEye` and `monika`, not the dark `ribbon` and `bowShadow`, so the syntax theme's dark text on it reads
- Claude Code: the selection is a cold blue in both variants (`sayoriEye` in light, `skirt` in dark), and no longer shares its colour with the hovered user message or sinks into the theme's pinks
- opencode light: added diff lines have a pale green background (20% of `monikaEye` over `paper`) and removed ones `natsuki`, so a diff no longer shows its lines alike on the pink tool panel

## [2.0.2] - 2026-09-21

### Changed

- `install.sh` now exits 2, not 1, on a usage error — an unknown flag, a relative `--config-home`/`--claude-home`, or an unknown `--component` — and `--help` ends with the `Exit` sentence naming every code it can produce; a missing dependency in the preflight still exits 1
- the installer's completions are now drift-checked against `install.sh` by the vendored [bash-best-practices](https://github.com/rokokol/bash-best-practices-skill) `check-sh.sh -c`, replacing `tests/check-completions.sh`
- `install.sh --help` says once, not twice, that components are additive and that `--uninstall --component` takes one out on its own: the paragraph about re-running a component already carried it
- `generate.sh --help` no longer repeats its own title line, and says instead that it writes `dist/`, which is committed for consumers without Nix
- `generate.sh` and `install.sh` move their header's caller-facing paragraph into `--help`, leaving the header to editor-only notes. `tests/run.sh -h|--help|help` now documents the suite, including that it reaches no network

### Fixed

- `completions/install.sh.bash` no longer uses `mapfile`, which the bash 3.2 a stock macOS ships does not have, so sourcing the completion there no longer fails with "mapfile: command not found"

## [2.0.1] - 2026-09-02

### Added

- `ddlc-report.css` speaks the inform level: `--ddlc-inform-ground` and `--ddlc-inform-border` (a dot ground under the ink with a blush frame in light, yuriShadow under a yuri frame on dark), plus a `.ddlc-inform` class shaped like the game's own dialog box — framed on all sides, everything centred, the ink doing the talking. Consumers that were rebuilding this from the raw palette's character names can now read it from the stylesheet like every other role

## [2.0.0] - 2026-09-01

### Changed

- **the repository is `ddlc-themes` now** — it stopped being terminal-only two applications ago. GitHub redirects the old URLs; the overlay attribute (`pkgs.ddlc-themes`), the package's `share/ddlc-themes/` path and the recommended flake input name follow the new name, which is the breaking half of the rename
- `install.sh` reworked onto the [huix-standard](https://github.com/rokokol/huix-standard) grammar, adapted to a config tree: `-h`/`-v` short flags, a preflight that installs nothing and prints exact per-distro guidance, and an install manifest at `~/.config/ddlc-themes/install-manifest`. Components stay additive, and re-running one sweeps its own stale files only

### Added

- `VERSION` at the repo root as the one source of version: the package reads it, `install.sh -v|--version` prints it, CI asserts the changelog heading matches
- `./install.sh --uninstall` removes an install by its manifest — `--uninstall --component btop` takes a single application's themes out and keeps the rest; installs made before the manifest existed fall back to the known layout for this one release
- tab completion for the installer, `source completions/install.sh.{bash,zsh}`, drift-checked against `install.sh` by `tests/check-completions.sh`
- `tests/run.sh` — the installer's contract as a fast suite, also run by `nix flake check`: manifest, per-component sweep, selective uninstall, staging, the refusal path per distro
- `tests/distro.sh` — the full preflight→guidance→install→uninstall cycle inside real `debian`, `ubuntu`, `arch` and `fedora` containers, with four per-distro CI badges (push, weekly cron, never pull requests)

- matplotlib styles and colormaps — `ddlc.mplstyle`, `ddlc-dark.mplstyle` and `ddlc_cmaps.py`, moved over from [rokokol/huix](https://github.com/rokokol/huix) so the theme ships with the family instead of living in one rice; the light cycler's order is its colour-blind safety mechanism and the dark one is three colours because the palette is polarised. `docs/matplotlib-demo.py` renders the demo figures the README shows
- Claude Code themes, `ddlc-claude-code-{dark,light}.json` for `~/.claude/themes/` — the dark leans into the slots ddlc.nvim draws from base16 dark, blush text and neon pink frames, the light sits on the colours that actually read on paper, and every foreground slot is contrast-checked against its own ground
- `ddlc-report.css` — the matplotlib theme spoken in CSS for HTML reports: one file, light by default, dark under `prefers-color-scheme` with `data-theme` winning, the series as `--ddlc-series-*` custom properties; `docs/report-demo.html` renders the README screenshots
- an opencode theme, `ddlc-opencode.json` — one file for both variants, its `defs` carrying the palette by name so the mapping stays readable in place
- `generate.sh` takes the flat `palette.env` as a third input, because these three themes have more roles than sixteen base16 slots
- module switches `matplotlib.enable`, `claude-code.enable` and `opencode.enable`, deploy-only and variant-less — each application picks its own variant, and none of the switches touches the application's config
- `install.sh` components `matplotlib`, `claude-code` and `opencode`, with `--claude-home` for the one application that reads outside `~/.config`

### Changed

- `install.sh` accepts a staging `DESTDIR` and a `kitty|btop|all` component while retaining the short `--kitty` and `--btop` forms

## [1.0.0] - 2026-08-13

Split out of [rokokol/huix](https://github.com/rokokol/huix), where the kitty and btop generators were two hundred lines inside `ddlc-palette`'s `generate.sh`

### Added

- kitty and btop themes, light and dark, rendered from the base16 schemes in `ddlc-palette`
- `dist/`, committed for consumers without Nix, and `install.sh` that places btop's theme under the name it is found by
- `homeModules.default`, `overlays.default`
- checks: `dist/` is current, every slot is filled, the module wires both applications up and touches neither while disabled
- a weekly `palette-drift.yml` that re-renders against the palette's HEAD rather than the lock
