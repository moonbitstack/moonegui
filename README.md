<p align="center">
  <img src="docs/assets/logo.svg" alt="moonegui" width="92" height="92">
</p>

<h1 align="center">moonegui</h1>

<p align="center">Immediate-mode interfaces for MoonBit: a frame is a function of your state, and what it produces is a list of shapes any backend can draw.</p>

<p align="center">
  <a href="https://moonbitstack.github.io/moonegui/">Home</a> ·
  <a href="https://moonbitstack.github.io/moonegui/guide.html">Guide</a> ·
  <a href="https://moonbitstack.github.io/moonegui/api.html">API</a> ·
  <a href="https://mooncakes.io/docs/moonbitstack/moonegui">mooncakes.io</a>
</p>

---

## Two ways to write one interface

Write the frame as calls, one line per control, and read what happened to it on
the line below:

```moonbit
fn account(ui : @ctx.Ui, name : String, remember : Bool) -> (String, Bool) {
  @widget.heading(ui, "Account") |> ignore
  let name = @widget.edit(ui, name, hint="your name").0
  let remember = @widget.checkbox(ui, "Remember me", remember).0
  if @widget.button(ui, "Save").clicked {
    println("saved " + name)
  }
  (name, remember)
}
```

Or describe the interface as data — a tree of nodes, with a tag on every control
— and let the interpreter hand back what the user did:

```moonbit
let name_tag : @view.Tag = @view.Tag::new(1)

let remember_tag : @view.Tag = @view.Tag::new(2)

let save_tag : @view.Tag = @view.Tag::new(3)

fn account_tree(name : String, remember : Bool) -> Array[@view.View] {
  [
    @view.heading("Account"),
    @view.edit(name, name_tag, hint="your name"),
    @view.checkbox("Remember me", remember_tag, remember),
    @view.button("Save", save_tag),
  ]
}

fn account_step(
  ui : @ctx.Ui,
  interp : @view.Interp,
  name : String,
  remember : Bool,
) -> (String, Bool) {
  interp.show(ui, account_tree(name, remember))
  let mut name = name
  let mut remember = remember
  for event in interp.events() {
    match event {
      Edited(tag~, text~) => if tag == name_tag { name = text }
      Toggled(tag~, value~) => if tag == remember_tag { remember = value }
      Clicked(tag) => if tag == save_tag { println("saved " + name) }
      _ => ()
    }
  }
  (name, remember)
}
```

Both produce the same shapes for the same interface. The tree is not a second
renderer: it is a way of saying what a frame says, which is what lets one
interface be drawn on a canvas, as elements in a document, or into a frame
buffer without being written three times.

## Packages

This module is the core: the maths, layout, controls, tree and the contract a
backend answers to. It contains no foreign function, so it compiles and runs on
`wasm`, `wasm-gc`, `js` and `native`.

| Package | What it does |
|:--|:--|
| `emath` | `Vec2`, `Rect`, `Align`, `Margin`, and the interpolation everything else is built from |
| `id` | Ids derived from a parent and a piece of salt, connecting a widget to the same widget next frame |
| `input` | Host events, folded once a frame into the state widgets ask questions of |
| `mem` | What survives a frame: focus, the dragged widget, and a value per widget |
| `paint` | Colours, strokes, fonts, and the five shapes a frame is made of |
| `layout` | Where things go: cursors, flows and bounds a tree is measured against |
| `hit` | What the pointer is over, and the `Response` a widget answers with |
| `text` | Breaking, aligning, eliding, measuring, and turning a click into a caret |
| `ctx` | The frame itself, `Ui`, and the `Style` everything is drawn in |
| `widget` | The controls, from a label to a table |
| `view` | The tree: nodes, measurement, incremental interpreter, and the HTML subset frontend |
| `back` | The backend contract: three ways to measure, nine to draw, and a recorder |
| `surf` | Layout engine and app bridge emitting unified `moonsurf.Frame` output |
| `laws` | Formal properties proved over the small geometry and layout helpers |

## Design

**The core is synchronous.** A frame is a function the host calls —
`ctx.run(raw, ui)` — rather than a loop the library owns. Time, input and
repainting belong to the host.

**A backend measures and draws, nothing more.** Twelve functions: measure a
string, a fitting prefix and a line height; then five shapes. No triangulation,
no glyph atlas, no shader in the library.

**Hit testing uses the previous frame's rectangles.** This frame's widgets do
not exist yet when the pointer has to be matched to one. Feed one frame after
mounting an interface; every real host loop is already continuous.

**A tree is data, and only what changed is built again.** Every node is a value,
so this frame's tree can be compared with the previous one. A subtree whose data
is unchanged, in the same rectangle, with nothing incoming able to touch it, is
replayed instead of built again.

## Use it

```bash
moon add moonbitstack/moonegui
```

A frame in full. A host supplies the four backend calls that measure text and
the draw calls for the shapes returned by `ctx.run`:

```moonbit
let rec = @back.Rec::new()
let ctx = @ctx.Ctx::new(rec)
let screen = @emath.Rect::of({ x: 0.0, y: 0.0 }, { x: 360.0, y: 180.0 })
let raw = @input.Raw::new(screen)
let out = ctx.run(raw, fn(ui) {
  @widget.heading(ui, "First frame") |> ignore
  @widget.label(ui, "A frame is a list of shapes.") |> ignore
})
assert_eq(out.shapes.length(), 2)
```

### Layout, style and memory

Layout measures children before drawing them: rows, columns, equal-column grids,
alignment across and along the flow, gaps, padding, and minimum and maximum
sizes. Style is one value on the context rather than a cascade; changing the
look means handing the context another `@ctx.Style`.

The context also keeps frame memory: which widget holds focus, which one is
being dragged, caret positions and one scroll value per widget. Widgets hold no
state of their own.

### HTML subset and unified frames

`@view.from_html` compiles an HTML plus CSS-subset fragment (`h1`..`h3`, `p`,
`button`, `input` for text, checkbox and range, `hr`, rows and columns) through
`moonxml` into the same declarative `View` tree; no DOM is built. The `surf`
package adapts immediate-mode apps, theme modes and layout to a unified
`moonsurf.Frame` output, which a host can paint on a 2D canvas or map to DOM
elements.

```moonbit
let view = @view.from_html(
  "<section><h1>Live</h1><button data-tag='7'>Run</button></section>",
)
let interp = @view.Interp::with_seed("readme")
let ctx = @ctx.Ctx::new(@back.Rec::new())
let screen = @emath.Rect::of({ x: 0.0, y: 0.0 }, { x: 320.0, y: 160.0 })
for round in 0..<2 {
  let _ = ctx.run(@input.Raw::new(screen), fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  if round == 1 {
    assert_eq(interp.rebuilt(), 0)
  }
}
```

## Widgets

| Group | Functions |
|:--|:--|
| Text | `label`, `weak`, `heading`, `caption`, `hyperlink`, `badge` |
| Buttons | `button`, `accent_button`, `quiet_button` |
| Choices | `checkbox`, `radio`, `switch`, `slider`, `drag_value`, `combo`, `tabs` |
| Fields | `edit`, `text_area` |
| Containers | `group`, `scroll_area`, `list`, `table`, `separator`, `coloured_rule` |
| Motion | `progress`, `spinner` |

Every control takes the value it shows and returns the new value together with
its `Response`. Every page of the documentation site is one full-viewport canvas
drawn by this library compiled to JavaScript: header, section navigation,
environment panel, footer, scroll rail, prose, code plates and the live
exhibits all arrive as frames, and the host only rasterises draw commands and
forwards browser events.

## Documentation

- **Home** — [moonbitstack.github.io/moonegui](https://moonbitstack.github.io/moonegui/)
- **Guide** — [build a frame step by step](https://moonbitstack.github.io/moonegui/guide.html)
- **API reference** — [every package and declaration](https://moonbitstack.github.io/moonegui/api.html)
- **Showcase** — [typewriter desk, widget wall and source lab](https://moonbitstack.github.io/moonegui/showcase.html)
- **mooncakes.io** — [package page and versions](https://mooncakes.io/docs/moonbitstack/moonegui)

## Conformance

CI verifies all four targets (`wasm`, `wasm-gc`, `js`, `native`) on `ubuntu-26.04`, `macos-26`, and `windows-2025`, runs a parallel `conformance` job covering `moon prove src/laws` and `scripts/verify_conformance.py` (CSS box/margin/align/placer geometry equations, HTML-to-View memoization, Tab focus ring, 4-state theme resolution, and live `moonsurf/svg` XML validation via Python `xml.etree.ElementTree`), and runs an `e2e` job exercising the rendered browser interface.

## License

Apache-2.0.
