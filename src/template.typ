// ============================================================================
//  Drummer Setlist – Typst template
//  ---------------------------------------------------------------------------
//  Layers of this file (each layer only calls the ones above it):
//    1. Configuration  – all colors, sizes, labels and layout values
//    2. Utilities      – deep-merge, get, clean
//    3. Parsing        – raw YAML  →  clean, complete dictionaries
//    4. Atoms          – badge, chip, section-badge, repeat-mark
//    5. Components     – roadmap, structure-table, notes, writing-lines …
//    6. Renderers      – render-song, render-divider, render-overview …
//    7. Entry point    – setlist(data, config: …)
//
//  Extending:
//    · New color / size / label  → add it to `default-config`, override via `config:`
//    · New section type          → add an entry to `config.section-kinds`
//    · New schedule item         → name it in `config.labels.items`, or pass a
//                                   custom renderer via `renderers:`
// ============================================================================


// ============================================================================
// 1. CONFIGURATION
// ============================================================================

/// English UI labels. Use with `config: (lang: "en", labels: labels-en)`.
#let labels-en = (
  overview: "Schedule",
  title: "Title",
  bpm: "BPM",
  time-signature: "Time",
  count-in: "Count-in",
  yes: "Yes",
  no: "No",
  first-line: "First line",
  special: "Special",
  ending: "Ending",
  notes: "Notes",
  section: "Part",
  drums: "Drums",
  repeat: "Rep.",
  page: "Page",
  untitled: "Untitled",
  team: "Team",
  items: (
    moderation: "Moderation",
    sermon: "Sermon",
    baptism: "Baptism",
  ),
)

#let default-config = (
  lang: "de",
  page: (
    paper: "a4",
    flipped: false,
    margin: (x: 14mm, top: 20mm, bottom: 16mm),
  ),
  fonts: (
    // The first installed family wins.
    body: ("Inter", "Helvetica Neue", "Arial", "Liberation Sans", "DejaVu Sans"),
  ),
  sizes: (
    body: 10pt,
    small: 8.5pt,
    label: 7pt,
    header: 8.5pt,
    title: 24pt,
    song-title: 16pt,
    badge: 9pt,
    chip-value: 13pt,
    bpm-value: 18pt,
  ),
  colors: (
    text: rgb("#1f2933"),
    muted: rgb("#7b8794"),
    line: rgb("#d9dee4"),
    notes-line: rgb("#aeb7c2"),
    surface: rgb("#f1f4f7"),
    surface-alt: rgb("#f9fafb"),
    accent: rgb("#1f3a5f"),
    on-accent: white,
    fallback: rgb("#718096"), // section without a known kind
    // Highlighted notes: fill = background, stroke = bar / label color
    special: (fill: rgb("#fff3cd"), stroke: rgb("#d99a00")),
    ending: (fill: rgb("#fde4e4"), stroke: rgb("#d64545")),
    warning: (fill: rgb("#ffe8cc"), stroke: rgb("#e8590c")), // e.g. "count-in: no"
  ),
  // Section kinds. A section name from the YAML is stripped of trailing digits
  // (Vs1 → Vs) and matched CASE-SENSITIVELY against `aliases`.
  // Kinds are checked in the order listed. German aliases are included on purpose.
  section-kinds: (
    intro: (aliases: ("VS", "Intro", "Vorspiel", "Prelude"), color: rgb("#64748b")),
    verse: (aliases: ("Vs", "Vers", "Verse", "V"), color: rgb("#2b6cb0")),
    prechorus: (aliases: ("PreCh", "PreChorus", "Pre-Chorus"), color: rgb("#7c3aed")),
    chorus: (aliases: ("Ch", "Chorus", "Refrain"), color: rgb("#d9480f")),
    bridge: (aliases: ("B", "Br", "Bridge"), color: rgb("#2f855a")),
    interlude: (aliases: ("Interlude", "Zwischenspiel", "Instr", "I"), color: rgb("#0e7490")),
  ),
  // Visible texts in the PDF. Default language: German (see `labels-en`).
  labels: (
    overview: "Ablauf",
    title: "Titel",
    bpm: "BPM",
    time-signature: "Takt",
    count-in: "Einzählen",
    yes: "Ja",
    no: "Nein",
    first-line: "Anfang",
    special: "Besonderheit",
    ending: "Ende",
    notes: "Notizen",
    section: "Teil",
    drums: "Drums",
    repeat: "Wdh.",
    page: "Seite",
    untitled: "Ohne Titel",
    team: "Team",
    // Names of non-song schedule items (YAML key → text)
    items: (
      moderation: "Moderation",
      sermon: "Predigt",
      baptism: "Taufe",
    ),
  ),
  layout: (
    // Document
    show-overview: true, // schedule overview at the top
    overview-page-break: false, // page break after the overview?
    page-break-per-song: false, // every song on its own page?
    // Song card
    show-roadmap: true, // badge chain summarizing the structure
    show-structure-header: true, // column headings of the structure table
    song-gap: 5mm, // space between cards
    divider-gap: 3mm, // space around moderation / sermon / …
    radius: 4pt,
    border-width: 0.9pt,
    card-inset: (x: 10pt, y: 8pt),
    header-inset: (x: 10pt, y: 8pt),
    section-col-width: 24mm,
    repeat-col-width: 14mm,
    row-inset: (x: 6pt, y: 5pt),
    block-spacing: 8pt, // space between roadmap / table / notes / lines
    roadmap-leading: 7pt, // line spacing when the badge chain wraps
    // Handwritten notes area
    notes-lines: 3, // 0 = hide
    notes-line-spacing: 7mm,
    notes-line-dash: "dotted",
    notes-line-thickness: 0.6pt,
    // Overview table
    overview-number-width: 8mm,
    overview-col-widths: (14mm, 14mm, 22mm), // BPM, time signature, count-in
  ),
)


// ============================================================================
// 2. UTILITIES
// ============================================================================

/// Recursively merges two dictionaries; `override` wins.
#let deep-merge(base, override) = {
  let result = base
  for (key, value) in override {
    let existing = result.at(key, default: none)
    if type(value) == dictionary and type(existing) == dictionary {
      result.insert(key, deep-merge(existing, value))
    } else {
      result.insert(key, value)
    }
  }
  result
}

/// Safe lookup: returns `default` if the dict, the key or the value is missing/null.
#let get(dict, key, default: none) = {
  if type(dict) != dictionary { return default }
  let value = dict.at(key, default: none)
  if value == none { default } else { value }
}

/// Converts a value to a trimmed string (line breaks → spaces).
/// Empty values become `none`.
#let clean(value) = {
  if value == none { return none }
  let s = str(value).replace(regex("\s*\n\s*"), " ").trim()
  if s == "" { none } else { s }
}

/// Splits a schedule entry `(song: …)` into `(kind, value)`.
#let entry-parts(entry) = {
  if type(entry) == dictionary and entry.len() > 0 {
    let kind = entry.keys().first()
    (kind, entry.at(kind))
  } else if type(entry) == str {
    (entry, none)
  } else {
    ("unknown", none)
  }
}

/// Uppercases the first letter – fallback label for unknown schedule items.
#let capitalize(s) = upper(s.first()) + s.slice(1)


// ============================================================================
// 3. PARSING  (raw data → reliable structure, so renderers need no checks)
// ============================================================================

#let parse-structure-entry(raw) = (
  section: clean(get(raw, "section")),
  drums: clean(get(raw, "drums")),
  repeat: get(raw, "repeat", default: 1),
)

#let parse-song(raw, cfg) = {
  let tempo = get(raw, "tempo", default: (:))
  let notes = get(raw, "notes", default: (:))
  (
    title: clean(get(raw, "title")),
    first-line: clean(get(raw, "first_line")),
    bpm: get(tempo, "bpm"),
    time-signature: clean(get(tempo, "time_signature")),
    count-in: get(tempo, "count_in"), // none = unknown
    structure: get(raw, "structure", default: ()).map(parse-structure-entry),
    special: clean(get(notes, "special")),
    ending: clean(get(notes, "ending")),
  )
}


// ============================================================================
// 4. ATOMS
// ============================================================================

/// Color for a section name ("Vs2" → verse color).
#let section-color(name, cfg) = {
  if name == none { return cfg.colors.fallback }
  let base = name.replace(regex("[0-9]+$"), "")
  for (_, kind) in cfg.section-kinds {
    if base in kind.aliases { return kind.color }
  }
  cfg.colors.fallback
}

/// Colored label (pill).
#let badge(body, fill, cfg) = box(
  fill: fill,
  radius: 2.5pt,
  inset: (x: 5pt, y: 2.5pt),
  text(fill: cfg.colors.on-accent, size: cfg.sizes.badge, weight: "bold", body),
)

#let section-badge(name, cfg) = badge(
  if name == none { "–" } else { name },
  section-color(name, cfg),
  cfg,
)

/// "×2" marker; nothing for 1× or invalid values.
#let repeat-mark(n, cfg) = {
  if type(n) == int and n > 1 {
    text(fill: cfg.colors.accent, weight: "bold", size: cfg.sizes.chip-value)[×#n]
  }
}

/// Small info tile: label on top, large value below.
#let chip(label, value, cfg, value-size: none, palette: none) = {
  let size = if value-size == none { cfg.sizes.chip-value } else { value-size }
  let fill = if palette == none { white } else { palette.fill }
  let stroke = if palette == none { cfg.colors.line } else { palette.stroke }
  box(
    fill: fill,
    stroke: 0.8pt + stroke,
    radius: 3pt,
    inset: (x: 8pt, y: 4pt),
    stack(
      spacing: 2pt,
      text(size: cfg.sizes.label, fill: cfg.colors.muted, weight: "bold", upper(label)),
      text(size: size, weight: "bold", value),
    ),
  )
}


// ============================================================================
// 5. COMPONENTS
// ============================================================================

/// Card header: number, title, optional first line.
#let song-header(song, number, cfg) = block(
  width: 100%,
  above: 0pt,
  below: 0pt,
  fill: cfg.colors.accent,
  inset: cfg.layout.header-inset,
  grid(
    columns: (auto, 1fr),
    column-gutter: 10pt,
    align: horizon,
    circle(
      radius: 11pt,
      fill: cfg.colors.on-accent,
      inset: 0pt,
      align(center + horizon, text(weight: "bold", fill: cfg.colors.accent)[#number]),
    ),
    stack(
      spacing: 3pt,
      text(
        size: cfg.sizes.song-title,
        weight: "bold",
        fill: cfg.colors.on-accent,
        if song.title == none { cfg.labels.untitled } else { song.title },
      ),
      if song.first-line != none {
        text(
          size: cfg.sizes.small,
          style: "italic",
          fill: cfg.colors.on-accent.transparentize(25%),
        )[#cfg.labels.first-line: #song.first-line]
      },
    ),
  ),
)

/// Strip with BPM / time signature / count-in. A missing count-in is highlighted.
#let song-chips(song, cfg) = {
  let l = cfg.labels
  let chips = (
    if song.bpm != none { chip(l.bpm, str(song.bpm), cfg, value-size: cfg.sizes.bpm-value) },
    if song.time-signature != none { chip(l.time-signature, song.time-signature, cfg) },
    if song.count-in != none {
      chip(
        l.count-in,
        if song.count-in { l.yes } else { l.no },
        cfg,
        palette: if song.count-in { none } else { cfg.colors.warning },
      )
    },
  ).filter(c => c != none)

  if chips.len() > 0 {
    block(
      width: 100%,
      above: 0pt,
      below: 0pt,
      fill: cfg.colors.surface,
      inset: cfg.layout.header-inset,
      stack(dir: ltr, spacing: 8pt, ..chips),
    )
  }
}

/// Chain of sections for quick orientation ("Ch › Vs › Ch ×2").
#let roadmap(structure, cfg) = {
  let separator = text(fill: cfg.colors.muted)[#h(3pt)›#h(3pt)]
  let parts = structure.map(e => {
    section-badge(e.section, cfg)
    if type(e.repeat) == int and e.repeat > 1 {
      text(fill: cfg.colors.accent, weight: "bold", size: cfg.sizes.small)[ ×#e.repeat]
    }
  })
  par(leading: cfg.layout.roadmap-leading, parts.join(separator))
}

/// Main table: section | drum instruction | repeat count.
#let structure-table(structure, cfg) = {
  let l = cfg.labels
  let head-cell(body) = text(
    size: cfg.sizes.label,
    weight: "bold",
    fill: cfg.colors.muted,
    upper(body),
  )
  let header = if cfg.layout.show-structure-header {
    (table.header(head-cell(l.section), head-cell(l.drums), align(center, head-cell(l.repeat))),)
  } else { () }

  let cells = structure
    .map(e => (
      section-badge(e.section, cfg),
      if e.drums != none { text(weight: "medium")[#e.drums] },
      repeat-mark(e.repeat, cfg),
    ))
    .flatten()

  table(
    columns: (cfg.layout.section-col-width, 1fr, cfg.layout.repeat-col-width),
    inset: cfg.layout.row-inset,
    align: (left + horizon, left + horizon, center + horizon),
    stroke: (x, y) => (bottom: 0.5pt + cfg.colors.line),
    fill: (x, y) => if y > 0 and calc.even(y) { cfg.colors.surface-alt },
    ..header,
    ..cells,
  )
}

/// Colored note with a bar on the left.
#let note-box(label, body, palette, cfg) = block(
  width: 100%,
  fill: palette.fill,
  stroke: (left: 3pt + palette.stroke),
  radius: (right: 2pt),
  inset: (x: 9pt, y: 6pt),
  stack(
    spacing: 3pt,
    text(size: cfg.sizes.label, weight: "bold", fill: palette.stroke.darken(25%), upper(label)),
    text(weight: "medium", body),
  ),
)

/// "Special" and "ending" notes side by side (only those that exist).
#let notes-row(song, cfg) = {
  let boxes = (
    if song.special != none { note-box(cfg.labels.special, song.special, cfg.colors.special, cfg) },
    if song.ending != none { note-box(cfg.labels.ending, song.ending, cfg.colors.ending, cfg) },
  ).filter(b => b != none)

  if boxes.len() > 0 {
    grid(columns: (1fr,) * boxes.len(), column-gutter: 6pt, ..boxes)
  }
}

/// Dotted lines for handwritten notes.
#let writing-lines(cfg) = {
  let n = cfg.layout.notes-lines
  if n > 0 {
    block(width: 100%, {
      text(size: cfg.sizes.label, weight: "bold", fill: cfg.colors.muted, upper(cfg.labels.notes))
      for _ in range(n) {
        v(cfg.layout.notes-line-spacing, weak: false)
        line(
          length: 100%,
          stroke: (
            paint: cfg.colors.notes-line,
            thickness: cfg.layout.notes-line-thickness,
            dash: cfg.layout.notes-line-dash,
          ),
        )
      }
    })
  }
}


// ============================================================================
// 6. RENDERERS
//    Uniform signature: (value, ctx, cfg) → content
//    ctx = (kind: "song", number: 3)   – `number` counts songs only
// ============================================================================

#let render-song(value, ctx, cfg) = {
  let song = parse-song(value, cfg)
  if cfg.layout.page-break-per-song and ctx.number > 1 { pagebreak(weak: true) }

  let body-parts = (
    if cfg.layout.show-roadmap and song.structure.len() > 0 { roadmap(song.structure, cfg) },
    if song.structure.len() > 0 { structure-table(song.structure, cfg) },
    notes-row(song, cfg),
    writing-lines(cfg),
  ).filter(p => p != none)

  block(
    width: 100%,
    breakable: false,
    clip: true,
    stroke: cfg.layout.border-width + cfg.colors.accent,
    radius: cfg.layout.radius,
    {
      song-header(song, ctx.number, cfg)
      song-chips(song, cfg)
      block(
        width: 100%,
        above: 0pt,
        below: 0pt,
        inset: cfg.layout.card-inset,
        stack(spacing: cfg.layout.block-spacing, ..body-parts),
      )
    },
  )
  v(cfg.layout.song-gap)
}

/// Divider band for moderation / sermon / baptism / … (also the fallback for unknown kinds).
#let render-divider(value, ctx, cfg) = {
  let label = get(cfg.labels.items, ctx.kind, default: capitalize(ctx.kind))
  let detail = if type(value) == str { clean(value) } else { clean(get(value, "note")) }
  let rule = line(length: 100%, stroke: 0.8pt + cfg.colors.line)

  block(width: 100%, breakable: false, above: 0pt, below: cfg.layout.divider-gap, {
    grid(
      columns: (1fr, auto, 1fr),
      column-gutter: 10pt,
      align: horizon,
      rule,
      text(
        size: cfg.sizes.small,
        weight: "bold",
        fill: cfg.colors.muted,
        tracking: 0.08em,
        upper(label) + if detail != none { [ – #detail] },
      ),
      rule,
    )
  })
}

/// Schedule overview: number | title | BPM | time signature | count-in
#let render-overview(schedule, cfg) = {
  let l = cfg.labels
  let head-cell(body) = text(
    size: cfg.sizes.label,
    weight: "bold",
    fill: cfg.colors.muted,
    upper(body),
  )
  let cells = ()
  let number = 0

  for entry in schedule {
    let (kind, value) = entry-parts(entry)
    if kind == "song" {
      number += 1
      let s = parse-song(value, cfg)
      cells += (
        text(weight: "bold", fill: cfg.colors.accent)[#number],
        text(weight: "bold", if s.title == none { l.untitled } else { s.title }),
        if s.bpm != none { str(s.bpm) },
        if s.time-signature != none { s.time-signature },
        if s.count-in == none { [] } else if s.count-in { l.yes } else {
          text(fill: cfg.colors.warning.stroke, weight: "bold", l.no)
        },
      )
    } else {
      let label = get(l.items, kind, default: capitalize(kind))
      cells += (
        [],
        table.cell(
          colspan: 4,
          text(fill: cfg.colors.muted, style: "italic", label),
        ),
      )
    }
  }

  block(below: 8mm, {
    text(size: cfg.sizes.label, weight: "bold", fill: cfg.colors.muted, tracking: 0.08em, upper(l.overview))
    v(2pt)
    table(
      columns: (cfg.layout.overview-number-width, 1fr, ..cfg.layout.overview-col-widths),
      inset: (x: 5pt, y: 4pt),
      align: (center + horizon, left + horizon, center + horizon, center + horizon, center + horizon),
      stroke: (x, y) => (bottom: 0.5pt + cfg.colors.line),
      table.header(
        [], head-cell(l.title), head-cell(l.bpm),
        head-cell(l.time-signature), head-cell(l.count-in),
      ),
      ..cells,
    )
  })
}

/// Title block with event, team and date.
#let render-title(meta, cfg) = {
  let event = clean(get(meta, "event"))
  let details = (
    clean(get(meta, "team")),
    clean(get(meta, "date")),
  ).filter(x => x != none)

  block(below: 6mm, {
    if event != none {
      text(size: cfg.sizes.title, weight: "bold", fill: cfg.colors.accent, event)
      linebreak()
    }
    if details.len() > 0 {
      text(size: cfg.sizes.body, fill: cfg.colors.muted, details.join([ · ]))
    }
  })
}

/// Walks through the schedule and calls the matching renderer for each entry.
#let render-schedule(schedule, cfg, renderers) = {
  let number = 0
  for entry in schedule {
    let (kind, value) = entry-parts(entry)
    if kind == "song" { number += 1 }
    let render = renderers.at(kind, default: render-divider)
    render(value, (kind: kind, number: number), cfg)
  }
}

/// Running header (from page 2 on) and footer with page number.
#let running-header(meta, cfg) = context {
  if here().page() > 1 {
    let parts = (clean(get(meta, "event")), clean(get(meta, "team")), clean(get(meta, "date")))
    set text(size: cfg.sizes.header, fill: cfg.colors.muted)
    parts.filter(x => x != none).join([ · ])
    v(-4pt)
    line(length: 100%, stroke: 0.5pt + cfg.colors.line)
  }
}

#let running-footer(cfg) = context align(
  right,
  text(size: cfg.sizes.header, fill: cfg.colors.muted)[
    #cfg.labels.page #counter(page).display("1 / 1", both: true)
  ],
)


// ============================================================================
// 7. ENTRY POINT
// ============================================================================

/// Builds the whole document from the YAML data.
///
/// - data: parsed YAML (`yaml("setlist.yaml")`)
/// - config: dictionary overriding `default-config` (merged recursively)
/// - renderers: dictionary `kind → (value, ctx, cfg) => content` for custom or
///   replaced schedule items
#let setlist(data, config: (:), renderers: (:)) = {
  let cfg = deep-merge(default-config, config)
  let meta = get(data, "metadata", default: (:))
  let schedule = get(data, "schedule", default: ())
  let all-renderers = (song: render-song) + renderers

  set document(title: clean(get(meta, "event")), author: clean(get(meta, "team")))
  set page(
    paper: cfg.page.paper,
    flipped: cfg.page.flipped,
    margin: cfg.page.margin,
    header: running-header(meta, cfg),
    footer: running-footer(cfg),
  )
  set text(
    font: cfg.fonts.body,
    size: cfg.sizes.body,
    fill: cfg.colors.text,
    lang: cfg.lang,
  )

  render-title(meta, cfg)
  if cfg.layout.show-overview {
    render-overview(schedule, cfg)
    if cfg.layout.overview-page-break { pagebreak() }
  }
  render-schedule(schedule, cfg, all-renderers)
}
