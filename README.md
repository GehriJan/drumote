# Drummer Setlist (Typst)

A [Typst](https://typst.app) template that turns drummer's notes written in YAML into a clear, printable PDF: a schedule overview, and for every song the BPM, time signature, count-in, structure with drum instructions, and room for handwritten notes.

![Preview](docs/preview.png)

A complete example PDF is in [`docs/beispiel.pdf`](docs/beispiel.pdf).

## Quick start

1. [Install Typst](https://github.com/typst/typst#installation) (or use the Typst web app).
2. Compile:

   ```sh
   typst compile main.typ setlist.pdf
   ```

   Without further arguments `examples/gottesdienst.yaml` is used. To use your own file:

   ```sh
   typst compile main.typ setlist.pdf --input file=setlists/2026-09-13.yaml
   ```

   Typst may only read files inside the project folder. If your YAML file lives elsewhere, pass a common parent directory with `--root`.

3. Live preview while editing: `typst watch main.typ setlist.pdf`

The font *Inter* is used if installed; otherwise the fallback list applies (Arial, Liberation Sans, DejaVu Sans). Change it via `fonts.body`.

## Project structure

```
.
├── main.typ                      Entry point: reads the YAML, calls the template
├── template.typ                  The template (configuration, components, renderers)
├── examples/gottesdienst.yaml    Example setlist
├── schema/setlist.schema.json    JSON Schema: specification of the YAML format
├── scripts/validate.py           Validates YAML files against the schema
├── requirements.txt              Python dependencies for the validation script
└── docs/                         Preview image and example PDF
```

## YAML format

The formal specification is [`schema/setlist.schema.json`](schema/setlist.schema.json). In short:

```yaml
metadata:
  event: Sunday service      # required
  team: Team Leader's name                # optional
  date: 13 Sep 2026          # optional, free text

schedule:                    # order = order in the PDF
  - song:
      title: Bärenstark      # required
      first_line: ""         # optional, entry cue
      tempo:
        count_in: true       # false is highlighted in orange in the PDF
        time_signature: "4/4"
        bpm: 95
      structure:             # required
        - section: Chorus    # required
          drums: RockGroove  # optional
          repeat: 2          # optional, default 1
      notes:
        special: Crash on 2 and 4   # yellow box
        ending: Big finish          # red box
  - moderation:              # every other key becomes a divider band
  - sermon:
  - baptism:
```

- Every entry in `schedule` has exactly one key. `song` is a song; all others (`moderation`, `sermon`, `baptism`, or your own) are rendered as a divider band. You can add an optional text: `- moderation: Welcome`.
- Empty fields (`drums:`, `special:`) are allowed and simply not shown.
- Unknown fields (for example the typo `drum:`) are reported as errors by the schema.

### Validation

The script checks one or more files and reports errors with line numbers:

```sh
pip install -r requirements.txt
python scripts/validate.py examples/gottesdienst.yaml
```

```
setlists/broken.yaml:7: schedule[0].song.tempo.bpm: 'fast' is not of type 'integer', 'null'
setlists/broken.yaml:12: schedule[0].song.structure[0].repeat: 0 is less than the minimum of 1
```

Exit code `0` means valid, `1` content errors, `2` file unreadable. This makes the script usable in CI or as a git hook.

### Editor support

With the VS Code extension [YAML (Red Hat)](https://marketplace.visualstudio.com/items?itemName=redhat.vscode-yaml) you get autocompletion and error highlighting while typing. Add this line at the top of your YAML file:

```yaml
# yaml-language-server: $schema=../schema/setlist.schema.json
```

The path is relative to the YAML file and may need adjusting.

## Customization

All values live in `default-config` in [`template.typ`](template.typ) and are overridden via `config:` in `main.typ`. You only need to specify what differs; the configuration is merged recursively.

```typst
#setlist(
  yaml(input-file),
  config: (
    colors: (accent: rgb("#5b2a86")),
    layout: (page-break-per-song: true, notes-lines: 5),
    page: (paper: "a5", margin: (x: 10mm, top: 16mm, bottom: 12mm)),
  ),
)
```

| Area | Purpose | Examples |
| --- | --- | --- |
| `lang` | Document language | `"de"`, `"en"` |
| `page` | Paper size and margins | `paper`, `flipped`, `margin` |
| `fonts` | Font families | `body` |
| `sizes` | Font sizes | `title`, `song-title`, `bpm-value`, `badge` |
| `colors` | Color palette | `accent`, `muted`, `special`, `ending`, `warning` |
| `section-kinds` | Section kinds with names and colors | `chorus`, `verse`, `bridge` |
| `labels` | All visible texts (language) | `bpm`, `count-in`, `items.moderation` |
| `layout` | Structure and spacing | `show-overview`, `page-break-per-song`, `notes-lines`, `show-roadmap` |

### Language of the PDF

The visible texts in the PDF default to German. A ready-made English set is exported as `labels-en`:

```typst
#import "template.typ": setlist, labels-en

#setlist(yaml(input-file), config: (lang: "en", labels: labels-en))
```

For any other language, override the entries of `labels` individually.

### Section colors

A section name from the YAML is stripped of trailing digits (`Vs2` becomes `Vs`) and matched case-sensitively against the `aliases` in `section-kinds`. This is how `VS` (intro, from German *Vorspiel*) is told apart from `Vs` (verse). To add a new kind:

```typst
config: (
  section-kinds: (
    outro: (aliases: ("Outro", "Ending"), color: rgb("#555555")),
  ),
)
```

Names that match nothing get the color `colors.fallback`.

### Custom schedule items

A new item such as `- offering:` is displayed as a divider band right away. To give it a proper label, extend `labels.items`:

```typst
config: (labels: (items: (offering: "Offering")))
```

If an item should look completely different, pass a custom renderer. It receives the YAML value, a context (`kind`, running song number) and the configuration:

```typst
#setlist(
  yaml(input-file),
  renderers: (
    offering: (value, ctx, cfg) => block(fill: cfg.colors.surface, inset: 8pt)[Offering],
  ),
)
```

## Structure of `template.typ`

The file is organized in layers; each layer only calls functions from the layers above it:

1. **Configuration**: `default-config`, `labels-en`
2. **Utilities**: `deep-merge`, `get`, `clean`, `entry-parts`
3. **Parsing**: `parse-song` turns raw YAML into complete, clean dictionaries
4. **Atoms**: `badge`, `chip`, `section-badge`, `repeat-mark`
5. **Components**: `song-header`, `roadmap`, `structure-table`, `notes-row`, `writing-lines`
6. **Renderers**: `render-song`, `render-divider`, `render-overview`, `render-schedule`
7. **Entry point**: `setlist(data, config:, renderers:)`

## License

No license has been chosen yet. Before publishing, add a `LICENSE` file (for example MIT).
