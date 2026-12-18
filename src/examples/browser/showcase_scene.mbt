// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// State of the typewriter desk: the paper model plus a small event log of
/// what the host delivered this frame.
pub struct TypewriterDesk {
  tw : Typewriter
  log : Array[String]
}

///|
pub fn TypewriterDesk::new() -> TypewriterDesk {
  let tw = Typewriter::new()
  tw.seed("A FRAME IS A FUNCTION OF STATE\nTYPE A KEY OR CLICK THE KEYS.\n")
  { tw, log: [], }
}

///|
fn event_line(ev : @spec.Event) -> String {
  match ev {
    @spec.Event::KeyDown(key~, mods~, repeat~) => {
      let k = match key {
        @spec.Key::Char(ch) => ch.to_string().to_upper()
        @spec.Key::Space => "SPACE"
        @spec.Key::Enter => "ENTER"
        @spec.Key::Backspace => "BACKSPACE"
        _ => "KEY"
      }
      "KEY_DOWN " +
      k +
      (if repeat { " (repeat)" } else { "" }) +
      (if mods.ctrl || mods.alt { " + mods" } else { "" })
    }
    @spec.Event::KeyUp(key~, ..) => {
      let k = match key {
        @spec.Key::Char(ch) => ch.to_string().to_upper()
        @spec.Key::Space => "SPACE"
        @spec.Key::Enter => "ENTER"
        @spec.Key::Backspace => "BACKSPACE"
        _ => "KEY"
      }
      "KEY_UP   " + k
    }
    @spec.Event::Pointer(kind~, x~, y~, ..) => {
      let k = match kind {
        @spec.PointerKind::Down => "POINTER_DOWN"
        @spec.PointerKind::Up => "POINTER_UP"
        @spec.PointerKind::Move => "POINTER_MOVE"
        @spec.PointerKind::Cancel => "POINTER_CANCEL"
      }
      k + " " + fmt_int(x) + "," + fmt_int(y)
    }
    @spec.Event::Focus(true) => "FOCUS true"
    @spec.Event::Focus(false) => "FOCUS false"
    @spec.Event::Text(t) => "TEXT \"" + t + "\""
    @spec.Event::Wheel(dy~, ..) => "WHEEL " + fmt_int(dy)
    _ => "EVENT"
  }
}

///|
pub fn TypewriterDesk::on_events(
  self : TypewriterDesk,
  events : Array[@spec.Event],
  now : Double,
) -> Unit {
  for ev in events {
    match ev {
      @spec.Event::Pointer(..)
      | @spec.Event::KeyDown(..)
      | @spec.Event::KeyUp(..) => self.log.push(event_line(ev))
      @spec.Event::Focus(_) | @spec.Event::Text(_) =>
        self.log.push(event_line(ev))
      _ => ()
    }
  }
  while self.log.length() > 8 {
    self.log.remove(0) |> ignore
  }
  self.tw.on_events(events, now)
}

///|
fn type_phrase(tw : Typewriter, phrase : String, now : Double) -> Unit {
  for i in 0..<phrase.length() {
    let ch = phrase[i]
    let label = if ch == ' ' { "SPACE" } else { ch.to_string().to_upper() }
    tw.press(label, now)
  }
}

///|
/// Draw the typewriter desk section: the machine on the left, an input
/// monitor with held keys, event log and controls on the right.
pub fn draw_typewriter_scene(
  ui : @ctx.Ui,
  desk : TypewriterDesk,
  width : Double,
  height : Double,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  ignore(dt)
  ignore(reduced)
  let pad = if width < 640.0 { 10.0 } else { 18.0 }
  let outer = rect_of(pad, pad, width - pad * 2.0, height - pad * 2.0)
  let body = draw_panel(
    ui, outer, look, "TW", "TYPEWRITER DESK", "INPUT -> TIMING -> PAPER",
  )
  let narrow = outer.width() < 760.0
  let gap = if narrow { 10.0 } else { 16.0 }
  let tw_rect = if narrow {
    rect_of(body.min.x, body.min.y, body.width(), body.height() * 0.64)
  } else {
    rect_of(body.min.x, body.min.y, body.width() * 0.58, body.height())
  }
  let mon_rect = if narrow {
    rect_of(
      body.min.x,
      tw_rect.max.y + gap,
      body.width(),
      body.height() - tw_rect.height() - gap,
    )
  } else {
    rect_of(
      tw_rect.max.x + gap,
      body.min.y,
      body.width() - tw_rect.width() - gap,
      body.height(),
    )
  }
  // Machine plate.
  let plate = rect_of(
    tw_rect.min.x,
    tw_rect.min.y,
    tw_rect.width(),
    tw_rect.height(),
  )
  ui
  .painter()
  .rect(
    plate,
    fill=if look.dark {
      @paint.Color::rgb(19, 23, 23)
    } else {
      @paint.Color::rgb(245, 241, 231)
    },
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  draw_typewriter(ui, plate.shrink(8.0), look, desk.tw, now, narrow)
  // Monitor.
  let panel_bg = rect_of(
    mon_rect.min.x,
    mon_rect.min.y,
    mon_rect.width(),
    mon_rect.height(),
  )
  ui
  .painter()
  .rect(
    panel_bg,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let inner = panel_bg.shrink(12.0)
  let f_label = mono(9.0)
  let f_value = mono(11.0)
  let mut y = inner.min.y
  draw_text(ui, inner.min.x, y, "INPUT MONITOR", f_label, look.accent) |> ignore
  draw_text_right(
    ui,
    inner.max.x,
    y,
    "FRAME " + fmt_int(desk.tw.total.to_double()),
    f_label,
    look.muted,
  )
  y += 18.0
  let held = if desk.tw.held_keys.length() > 0 {
    desk.tw.held_keys.join(" + ")
  } else {
    "-"
  }
  let held_pointer = match desk.tw.held_pointer {
    Some(k) => k
    None => "-"
  }
  let rows : Array[(String, String)] = [
    ("KEYBOARD HELD", held),
    ("POINTER HELD", held_pointer),
    ("LAST STRIKE", if desk.tw.last_key == "" { "-" } else { desk.tw.last_key }),
    ("PAPER FEED", fmt2(desk.tw.feed) + " / " + fmt2(desk.tw.feed_target)),
  ]
  for row in rows {
    draw_text(ui, inner.min.x, y + 2.0, row.0, f_label, look.muted) |> ignore
    draw_text_right(
      ui,
      inner.max.x,
      y,
      row.1,
      f_value,
      if (row.0 == "POINTER HELD" && held_pointer != "-") ||
        (row.0 == "KEYBOARD HELD" && held != "-") {
        look.accent
      } else {
        look.ink
      },
    )
    y += 18.0
  }
  y += 4.0
  draw_text(
    ui,
    inner.min.x,
    y,
    "Press a key on your keyboard or hold one with the pointer on the",
    sans(11.0),
    look.muted,
  )
  |> ignore
  draw_text(
    ui,
    inner.min.x,
    y + 13.0,
    "machine. It stays pressed until released.",
    sans(11.0),
    look.muted,
  )
  |> ignore
  y += 32.0
  // Event log.
  let btns_h = 30.0
  let log_rect = rect_of(
    inner.min.x,
    y,
    inner.width(),
    inner.max.y - y - btns_h - 8.0,
  )
  ui
  .painter()
  .rect(log_rect, fill=look.panel, stroke=@paint.Stroke::new(1.0, look.rule))
  let log_font = mono(9.0)
  let mut ly = log_rect.min.y + 6.0
  let log_clip = log_rect.shrink(1.0)
  let log_lines = if desk.log.length() == 0 {
    ["waiting for input..."]
  } else {
    desk.log
  }
  let newest_first : Array[String] = []
  for i in 0..<log_lines.length() {
    let idx = log_lines.length() - 1 - i
    newest_first.push(log_lines[idx])
  }
  for i, line in newest_first {
    if i >= 7 {
      break
    }
    draw_text_in(
      ui,
      log_rect.min.x + 8.0,
      ly,
      line,
      log_font,
      if i == 0 {
        look.teal
      } else {
        look.muted
      },
      log_clip,
    )
    ly += 12.0
  }
  // Action row.
  let btn_rect = rect_of(
    inner.min.x,
    inner.max.y - btns_h,
    inner.width(),
    btns_h,
  )
  let btn_w = (btn_rect.width() - 8.0) / 2.0
  let action = rect_of(btn_rect.min.x, btn_rect.min.y, btn_w, btns_h)
  let clear = rect_of(
    btn_rect.min.x + btn_w + 8.0,
    btn_rect.min.y,
    btn_w,
    btns_h,
  )
  let resp_clear = hit_rect(ui, clear, "tw-clear", @hit.click)
  draw_key(
    ui,
    clear,
    look,
    "CLEAR PAPER",
    resp_clear.pressed,
    resp_clear.hovered,
  )
  if resp_clear.clicked {
    desk.tw.reset()
  }
  let resp_demo = hit_rect(ui, action, "tw-demo", @hit.click)
  draw_key(
    ui,
    action,
    look,
    "PRINT DEMO LINE",
    resp_demo.pressed,
    resp_demo.hovered,
  )
  if resp_demo.clicked {
    type_phrase(desk.tw, "HELLO FRAME", now)
  }
}

///|
/// State for the full widget wall: every control is a value here, the view
/// tree is rebuilt from it each frame and the interpreter reuses unchanged
/// subtrees.
pub struct WallState {
  mut tab : Int32
  mut check1 : Bool
  mut check2 : Bool
  mut radio1 : Bool
  mut radio2 : Bool
  mut toggle_on : Bool
  mut slider : Double
  mut drag : Double
  mut edit : String
  mut area : String
  mut combo_chosen : Int32
  mut combo_open : Bool
  mut list_sel : Int32
  mut table_sel : Int32
  mut group_open : Bool
  mut clicks : Int32
  mut last_event : String
  interp : @view.Interp
}

///|
pub fn WallState::new() -> WallState {
  {
    tab: 0,
    check1: true,
    check2: false,
    radio1: true,
    radio2: false,
    toggle_on: false,
    slider: 0.42,
    drag: 12.0,
    edit: "Ada",
    area: "A text area\nwith two rows.",
    combo_chosen: 0,
    combo_open: false,
    list_sel: 1,
    table_sel: 0,
    group_open: true,
    clicks: 0,
    last_event: "none yet - try a control above",
    interp: @view.Interp::with_seed("moonegui-wall"),
  }
}

///|
fn tag(n : Int32) -> @view.Tag {
  @view.Tag::new(n)
}

///|
fn wall_nodes(state : WallState) -> Array[@view.View] {
  // Text, motion and buttons.
  [
    @view.heading("Interface Kit"),
    @view.paragraph(
      "Every control takes the value it shows and returns the value the user made of it. Nothing in the tree holds a closure or a widget object.",
    ),
    @view.row([
      @view.badge("LIVE", tone=@ctx.Tone::Accent),
      @view.badge("FRAME"),
      @view.hyperlink("mooncakes.io", tag(223)),
    ]),
    @view.separator(),
    @view.row([
      @view.button("BUTTON", tag(220)),
      @view.accent_button("ACCENT", tag(221)),
      @view.quiet_button("QUIET", tag(222)),
    ]),
    @view.caption("clicked " + state.clicks.to_string() + " times"),
    @view.text("label / body text"),
    @view.weak_text("weak text role"),
    @view.separator(),
    @view.progress(0.62, width=220, label="frame pulse"),
  ]
}

///|
fn wall_choices(state : WallState) -> Array[@view.View] {
  [
    @view.checkbox("checkbox one", tag(202), state.check1),
    @view.checkbox("checkbox two", tag(203), state.check2),
    @view.row([
      @view.radio("radio a", tag(204), state.radio1),
      @view.radio("radio b", tag(205), state.radio2),
    ]),
    @view.row([@view.text("switch"), @view.switch(tag(206), state.toggle_on)]),
    @view.row([
      @view.text("slider"),
      @view.slider(tag(207), state.slider, width=180),
    ]),
    @view.row([
      @view.text("drag value"),
      @view.drag_value(tag(208), state.drag, width=84),
    ]),
    @view.combo(
      ["LOCAL", "CANVAS", "FRAME"],
      tag(211),
      state.combo_chosen,
      open=state.combo_open,
      width=180,
    ),
    @view.tabs(["ONE", "TWO", "THREE"], tag(201), state.tab),
  ]
}

///|
fn wall_fields(state : WallState, col_w : Double) -> Array[@view.View] {
  let w = @emath.clamp(col_w - 56.0, 160.0, 300.0)
  [
    @view.edit(state.edit, tag(209), hint="operator name", width=w),
    @view.text_area(state.area, tag(210), rows=2, width=w),
    @view.list(
      ["alpha", "beta", "gamma", "delta"],
      tag(213),
      state.list_sel,
      height=84,
    ),
    @view.table(
      ["CONTROL", "RETURNS"],
      [
        ["button", "Response"],
        ["slider", "Double"],
        ["checkbox", "Bool"],
        ["edit", "String"],
      ],
      tag(214),
      state.table_sel,
      width=w,
    ),
  ]
}

///|
fn wall_containers(state : WallState) -> Array[@view.View] {
  [
    @view.group(
      "folded section",
      state.group_open,
      tag(215),
      @view.column([
        @view.text("Group keeps its own open flag in the caller's state."),
        @view.spinner(0.2),
      ]),
    ),
    @view.space(6.0),
    @view.text("panel / group / scroll / list / table are containers too."),
  ]
}

///|
fn wall_view(
  state : WallState,
  body_w : Double,
  scroll_h : Double,
) -> @view.View {
  let cols = if body_w >= 700.0 { 2 } else { 1 }
  let gap = 14.0
  let col_w = if cols == 1 {
    body_w - 16.0
  } else {
    (body_w - gap - 16.0) / 2.0
  }
  let panels : Array[@view.View] = [
    @view.panel(@view.column(wall_nodes(state)), title="TYPE, MOTION & BUTTONS"),
    @view.panel(@view.column(wall_choices(state)), title="CHOICES & INPUTS"),
    @view.panel(@view.column(wall_fields(state, col_w)), title="FIELDS & DATA"),
    @view.panel(@view.column(wall_containers(state)), title="CONTAINERS"),
  ]
  let grid = @view.grid(cols, panels)
  @view.scroll(tag(298), scroll_h, @view.column([grid, @view.space(8.0)]))
}

///|
fn wall_apply_event(state : WallState, event : @view.Event) -> Unit {
  state.last_event = event_label(event)
  match event {
    @view.Event::Edited(tag=t, text=v) =>
      match t.value() {
        209 => state.edit = v
        210 => state.area = v
        _ => ()
      }
    @view.Event::Toggled(tag=t, value=v) =>
      match t.value() {
        202 => state.check1 = v
        203 => state.check2 = v
        204 => {
          state.radio1 = v
          if v {
            state.radio2 = false
          }
        }
        205 => {
          state.radio2 = v
          if v {
            state.radio1 = false
          }
        }
        206 => state.toggle_on = v
        215 => state.group_open = v
        _ => ()
      }
    @view.Event::Moved(tag=t, value=v) =>
      match t.value() {
        207 => state.slider = v
        208 => state.drag = v
        _ => ()
      }
    @view.Event::Chosen(tag=t, at=v) =>
      match t.value() {
        201 => state.tab = v
        211 => {
          state.combo_chosen = v
          state.combo_open = false
        }
        213 => state.list_sel = v
        214 => state.table_sel = v
        _ => ()
      }
    @view.Event::Opened(tag=t, open=v) =>
      if t.value() == 211 {
        state.combo_open = v
      }
    @view.Event::Clicked(t) =>
      match t.value() {
        220 | 221 | 222 => state.clicks = state.clicks + 1
        _ => ()
      }
  }
}

///|
pub fn draw_wall_scene(
  ui : @ctx.Ui,
  state : WallState,
  width : Double,
  height : Double,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  ignore(dt)
  let pad = if width < 640.0 { 10.0 } else { 18.0 }
  let outer = rect_of(pad, pad, width - pad * 2.0, height - pad * 2.0)
  let body = draw_panel(
    ui, outer, look, "WALL", "WIDGET WALL", "CONTROLS / LIVE",
  )
  let status_h = 24.0
  let view_h = body.height() - status_h
  let view_rect = rect_of(body.min.x, body.min.y, body.width(), view_h)
  let clipped = view_rect.shrink(1.0)
  let view = wall_view(state, body.width(), view_h)
  let phase = if reduced { 0.3 } else { (now * 0.45 % 1.0 + 1.0) % 1.0 }
  ui.cell(
    ui.next_id("wall-body"),
    view_rect,
    fn(sub) { state.interp.show_at(sub, view_rect, [view]) },
    clip=clipped,
  )
  for event in state.interp.events() {
    wall_apply_event(state, event)
  }
  let line_y = body.max.y - 18.0
  draw_text_in(
    ui,
    body.min.x,
    line_y,
    "EVENT  " + state.last_event,
    mono(10.0),
    look.muted,
    rect_of(body.min.x, line_y - 2.0, body.width() - 190.0, 16.0),
  )
  let stats = "REBUILT " +
    state.interp.rebuilt().to_string() +
    "  REUSED " +
    state.interp.reused().to_string() +
    "  PHASE " +
    fmt2(phase)
  draw_text_right(ui, body.max.x, line_y, stats, mono(10.0), look.accent)
}
