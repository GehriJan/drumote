// ============================================================================
//  Entry point – compile with:
//    typst compile main.typ setlist.pdf
//    typst compile main.typ out.pdf --input file=examples/other-setlist.yaml
// ============================================================================
#import "template.typ": labels-en, setlist

#let input-file = sys.inputs.at("file", default: "2026-12-13.yml")

#setlist(
  yaml(input-file),
  // Override only what should differ from the defaults.
  // All available options are listed in `default-config` in template.typ.
  config: (
    // lang: "en", labels: labels-en,       // English UI texts in the PDF
    // layout: (page-break-per-song: true, notes-lines: 4),
    // colors: (accent: rgb("#5b2a86")),
  ),
)
