// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The live source lab: an HTML subset or the small structural DSL is compiled
/// to a `View` tree and drawn by the real interpreter, with events patched
/// back into the tree exactly as an application would.
pub struct LabState {
  mut mode : String
  mut source : String
  mut dirty : Bool
  mut view : @view.View
  interp : @view.Interp
  mut last_event : String
}

///|
pub fn LabState::new() -> LabState {
  {
    mode: "html",
    source: "",
    dirty: true,
    view: @view.empty(),
    interp: @view.Interp::with_seed("moonegui-lab"),
    last_event: "",
  }
}

///|
pub fn LabState::set_source(
  self : LabState,
  mode : String,
  text : String,
) -> Unit {
  if self.mode != mode || self.source != text {
    self.mode = mode
    self.source = text
    self.dirty = true
    self.last_event = ""
  }
}

///|
fn LabState::rebuild(self : LabState) -> Unit {
  if !self.dirty {
    return
  }
  self.view = if self.mode == "dsl" {
    parse_dsl(self.source).0
  } else {
    @view.from_html(self.source)
  }
  self.interp.reset()
  self.dirty = false
}

///|
pub fn LabState::apply_events(self : LabState) -> Unit {
  for event in self.interp.events() {
    self.view = patch_view(self.view, event)
    self.last_event = event_label(event)
  }
}

///|
fn event_label(event : @view.Event) -> String {
  match event {
    Clicked(tag) => "Clicked(tag=" + tag.value().to_string() + ")"
    Toggled(tag~, value~) =>
      "Toggled(tag=" +
      tag.value().to_string() +
      ", value=" +
      value.to_string() +
      ")"
    Edited(tag~, ..) => "Edited(tag=" + tag.value().to_string() + ", text=...)"
    Moved(tag~, value~) =>
      "Moved(tag=" + tag.value().to_string() + ", value=" + fmt2(value) + ")"
    Chosen(tag~, at~) =>
      "Chosen(tag=" + tag.value().to_string() + ", at=" + at.to_string() + ")"
    Opened(tag~, open~) =>
      "Opened(tag=" +
      tag.value().to_string() +
      ", open=" +
      open.to_string() +
      ")"
  }
}

///|
fn view_nodes(view : @view.View) -> Int32 {
  match view {
    @view.View::Row(children~, ..)
    | @view.View::Column(children~, ..)
    | @view.View::Grid(children~, ..) => {
      let mut total = 1
      for child in children {
        total = total + view_nodes(child)
      }
      total
    }
    @view.View::Panel(child~, ..)
    | @view.View::Group(child~, ..)
    | @view.View::Scroll(child~, ..)
    | @view.View::Sized(child~, ..) => 1 + view_nodes(child)
    @view.View::Empty => 0
    _ => 1
  }
}

///|
/// Draw the preview surface. The code editor sits in the DOM next to this
/// canvas; the canvas shows the frame the tree compiler and interpreter make.
pub fn draw_lab(
  ui : @ctx.Ui,
  lab : LabState,
  width : Double,
  height : Double,
  look : Look,
) -> Unit {
  let pad = if width < 640.0 { 10.0 } else { 18.0 }
  let outer = rect_of(pad, pad, width - pad * 2.0, height - pad * 2.0)
  let meta = if lab.mode == "dsl" { "DSL" } else { "HTML SUBSET" }
  let body = draw_panel(ui, outer, look, "LAB", "LIVE VIEW PREVIEW", meta)
  let preview = rect_of(
    body.min.x,
    body.min.y,
    body.width(),
    body.height() - 26.0,
  )
  ui
  .painter()
  .rect(
    preview,
    fill=if look.dark {
      @paint.Color::rgb(18, 22, 22)
    } else {
      @paint.Color::rgb(246, 242, 233)
    },
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let inner = preview.shrink(14.0)
  lab.rebuild()
  let clipped = preview.shrink(1.0)
  ui.cell(
    ui.next_id("lab-body"),
    inner,
    fn(sub) { lab.interp.show_at(sub, inner, [lab.view]) },
    clip=clipped,
  )
  lab.apply_events()
  let caption_font = mono(10.0)
  let status_y = body.max.y - 18.0
  let event_text = if lab.last_event == "" {
    "EVENT  none yet - click, type or drag in the frame above"
  } else {
    "EVENT  " + lab.last_event
  }
  draw_text_in(
    ui,
    body.min.x,
    status_y,
    event_text,
    caption_font,
    look.muted,
    rect_of(body.min.x, status_y - 2.0, body.width() - 150.0, 16.0),
  )
  let stats = "NODES " +
    view_nodes(lab.view).to_string() +
    "  REBUILT " +
    lab.interp.rebuilt().to_string() +
    "  REUSED " +
    lab.interp.reused().to_string()
  draw_text_right(ui, body.max.x, status_y, stats, caption_font, look.accent)
}
