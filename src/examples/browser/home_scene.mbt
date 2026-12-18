// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// State of the operations desk on the home page. The control surface is drawn
/// with direct widget calls, the widget dock is a `View` tree through the
/// interpreter, and both share the same frame and style.
pub struct HomeState {
  mut auto : Bool
  mut grid : Bool
  mut guides : Bool
  mut mode : Int32
  mut density : Double
  mut drag : Double
  mut name : String
  mut channel : Int32
  mut combo_open : Bool
  mut editing : Bool
  mut tab : Int32
  mut dock_check : Bool
  mut dock_slider : Double
  mut dock_edit : String
  mut table_sel : Int32
  mut clicks : Int32
  mut last_action : String
  history : Array[Double]
  mut shapes : Int32
  mut rebuilt : Int32
  mut reused : Int32
  mut frames : Int32
  tw : Typewriter
  interp : @view.Interp
}

///|
pub fn HomeState::new() -> HomeState {
  let tw = Typewriter::new()
  tw.seed("HELLO FRAME\nCLICK A KEY OR TYPE.\n")
  {
    auto: true,
    grid: true,
    guides: false,
    mode: 0,
    density: 0.5,
    drag: 4.0,
    name: "",
    channel: 0,
    combo_open: false,
    editing: false,
    tab: 0,
    dock_check: true,
    dock_slider: 0.42,
    dock_edit: "",
    table_sel: 0,
    clicks: 0,
    last_action: "ready",
    history: [],
    shapes: 0,
    rebuilt: 0,
    reused: 0,
    frames: 0,
    tw,
    interp: @view.Interp::with_seed("moonegui-dock"),
  }
}

///|
fn htag(n : Int32) -> @view.Tag {
  @view.Tag::new(n)
}

///|
fn dock_view(state : HomeState, body_w : Double) -> @view.View {
  let w = @emath.clamp(body_w - 34.0, 130.0, 380.0)
  let content = match state.tab {
    0 =>
      @view.column([
        @view.checkbox("Auto sync", htag(311), state.dock_check),
        @view.edit(
          state.dock_edit,
          htag(313),
          hint="note for the frame",
          width=w,
        ),
        @view.slider(htag(312), state.dock_slider, width=w),
        @view.row([
          @view.button("SAVE", htag(315)),
          @view.accent_button("PUSH", htag(316)),
          @view.quiet_button("CLEAR", htag(317)),
        ]),
        @view.caption("clicks " + state.clicks.to_string()),
      ])
    1 =>
      @view.column([
        @view.table(
          ["NODE", "KIND", "STATE"],
          [
            ["root", "column", "reused"],
            ["tabs", "tab strip", "live"],
            ["table", "rows", "live"],
            ["slider", "range", "live"],
          ],
          htag(318),
          state.table_sel,
          width=w,
        ),
        @view.caption("chosen row " + state.table_sel.to_string()),
      ])
    _ =>
      @view.column([
        @view.paragraph(
          "A tree is data, so the interpreter compares it with the tree of the frame before and replays whatever did not change.",
        ),
        @view.row([
          @view.badge("LIVE"),
          @view.badge("VIEW", tone=@ctx.Tone::Plain),
          @view.spinner(0.2),
        ]),
      ])
  }
  @view.column([
    @view.tabs(["FORM", "DATA", "INFO"], htag(301), state.tab),
    content,
  ])
}

///|
fn dock_apply_event(state : HomeState, event : @view.Event) -> Unit {
  state.last_action = event_label(event)
  match event {
    @view.Event::Chosen(tag=t, at=v) =>
      match t.value() {
        301 => state.tab = v
        318 => state.table_sel = v
        _ => ()
      }
    @view.Event::Edited(tag=t, text=v) =>
      if t.value() == 313 {
        state.dock_edit = v
      }
    @view.Event::Toggled(tag=t, value=v) =>
      if t.value() == 311 {
        state.dock_check = v
      }
    @view.Event::Moved(tag=t, value=v) =>
      if t.value() == 312 {
        state.dock_slider = v
      }
    @view.Event::Clicked(t) =>
      match t.value() {
        315 | 316 => {
          state.clicks = state.clicks + 1
          state.last_action = "dock button " + t.value().to_string()
        }
        317 => {
          state.dock_edit = ""
          state.dock_slider = 0.42
          state.dock_check = true
        }
        _ => ()
      }
    @view.Event::Opened(..) => ()
  }
}

///|
fn draw_gauge(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  value : Double,
  label : String,
  look : Look,
  color : @paint.Color,
) -> Unit {
  let start = 2.356194
  let sweep = 4.712389
  arc_stroke(ui, cx, cy, r, start, start + sweep, 3.0, look.rule)
  let v = @emath.clamp(value, 0.0, 1.0)
  if v > 0.005 {
    arc_stroke(ui, cx, cy, r, start, start + sweep * v, 3.0, color)
  }
  for i in 0..<=4 {
    let a = start + sweep * i.to_double() / 4.0
    let p0 : @emath.Vec2 = {
      x: cx + @math.cos(a) * (r - 5.0),
      y: cy + @math.sin(a) * (r - 5.0),
    }
    let p1 : @emath.Vec2 = {
      x: cx + @math.cos(a) * (r - 2.0),
      y: cy + @math.sin(a) * (r - 2.0),
    }
    ui.painter().line(p0, p1, @paint.Stroke::new(1.0, look.rule))
  }
  let na = start + sweep * v
  let tip : @emath.Vec2 = {
    x: cx + @math.cos(na) * (r - 6.0),
    y: cy + @math.sin(na) * (r - 6.0),
  }
  ui.painter().line({ x: cx, y: cy, }, tip, @paint.Stroke::new(1.5, look.ink))
  ui.painter().circle({ x: cx, y: cy, }, 2.5, fill=color)
  draw_text_center(ui, cx, cy + r * 0.48, label, mono(8.0), look.muted)
}

///|
fn mode_name(mode : Int32) -> String {
  match mode {
    0 => "CONSOLE"
    1 => "COMPACT"
    _ => "POSTER"
  }
}

///|
fn channel_name(channel : Int32) -> String {
  match channel {
    0 => "LOCAL"
    1 => "FRAME"
    _ => "CANVAS"
  }
}

///|
fn draw_telemetry(
  ui : @ctx.Ui,
  state : HomeState,
  body : @emath.Rect,
  look : Look,
) -> Unit {
  if state.grid {
    draw_grid(ui, body, 16.0, fade(look.rule, 0.35))
  }
  let left_w = @emath.clamp(body.width() * 0.42, 150.0, 300.0)
  let gap = 14.0
  let left = rect_of(body.min.x, body.min.y, left_w, body.height())
  let right = rect_of(
    body.min.x + left_w + gap,
    body.min.y,
    body.width() - left_w - gap,
    body.height(),
  )
  let f_label = mono(8.5)
  let compact = body.height() < 200.0
  let big = if compact { 18.0 } else { 23.0 }
  let mut y = left.min.y
  draw_text(ui, left.min.x, y, "FRAMES RENDERED", f_label, look.muted) |> ignore
  y += 12.0
  draw_text(ui, left.min.x, y, state.frames.to_string(), mono(big), look.ink)
  |> ignore
  let shapes_x = left.min.x + left.width() * 0.52
  draw_text(ui, shapes_x, left.min.y, "SHAPES / FRAME", f_label, look.muted)
  |> ignore
  draw_text(
    ui,
    shapes_x,
    left.min.y + 12.0,
    state.shapes.to_string(),
    mono(big),
    look.accent,
  )
  |> ignore
  y += if compact { 25.0 } else { 30.0 }
  let reuse_ratio = if state.rebuilt + state.reused == 0 {
    0.0
  } else {
    state.reused.to_double() / (state.rebuilt + state.reused).to_double()
  }
  draw_text(
    ui,
    left.min.x,
    y,
    "REBUILT " +
    state.rebuilt.to_string() +
    "   REUSED " +
    state.reused.to_string(),
    f_label,
    look.muted,
  )
  |> ignore
  y += 14.0
  let avail = left.max.y - y - 4.0
  let r = @emath.clamp(avail / 2.0 - 2.0, 14.0, 46.0)
  let gcy = y + r + 8.0
  if left.width() > r * 3.3 && avail > 28.0 {
    let gx1 = left.min.x + r + 8.0
    let gx2 = left.min.x + left.width() - r - 8.0
    let load = @emath.clamp(state.shapes.to_double() / 260.0, 0.0, 1.0)
    draw_gauge(ui, gx1, gcy, r, load, "LOAD", look, look.teal)
    draw_gauge(ui, gx2, gcy, r, reuse_ratio, "REUSE", look, look.ochre)
  }
  // History chart.
  draw_text(ui, right.min.x, right.min.y, "SHAPE HISTORY", f_label, look.muted)
  |> ignore
  draw_text_right(
    ui,
    right.max.x,
    right.min.y,
    fmt2(state.density) + " / " + (if state.auto { "AUTO" } else { "HOLD" }),
    f_label,
    look.muted,
  )
  let chart = rect_of(
    right.min.x,
    right.min.y + 14.0,
    right.width(),
    right.height() - 34.0,
  )
  if chart.height() > 20.0 && chart.width() > 30.0 {
    ui
    .painter()
    .rect(
      chart,
      fill=if look.dark {
        @paint.Color::rgb(18, 21, 21)
      } else {
        @paint.Color::rgb(243, 239, 229)
      },
      stroke=@paint.Stroke::new(1.0, look.rule),
    )
    for i in 1..<=3 {
      let ry = chart.min.y + chart.height() * i.to_double() / 4.0
      ui
      .painter()
      .line(
        { x: chart.min.x + 4.0, y: ry, },
        { x: chart.max.x - 4.0, y: ry, },
        @paint.Stroke::new(1.0, fade(look.rule, 0.6)),
      )
    }
    let history = state.history
    let n = if history.length() > 44 { 44 } else { history.length() }
    if n > 0 {
      let mut peak = 80.0
      let count = history.length()
      for i in 0..<n {
        let v = history[count - n + i]
        if v > peak {
          peak = v
        }
      }
      let bw = chart.width() / n.to_double()
      let bar_w = if bw > 3.0 { bw - 1.5 } else { bw * 0.7 }
      let bar_w = if bar_w < 1.0 { 1.0 } else { bar_w }
      for i in 0..<n {
        let v = history[count - n + i]
        let h = @emath.clamp(v / peak, 0.0, 1.0) * (chart.height() - 8.0)
        let h = if h < 1.0 { 1.0 } else { h }
        let bx = chart.min.x + i.to_double() * bw + 1.0
        let by = chart.max.y - 3.0 - h
        let last = i == n - 1
        ui
        .painter()
        .rect(
          rect_of(bx, by, bar_w, h),
          fill=if last { look.accent } else { look.teal },
        )
      }
      let peak_label = fmt_int(peak)
      draw_text(
        ui,
        chart.max.x - text_width(ui, peak_label, mono(8.0)) - 4.0,
        chart.min.y + 3.0,
        peak_label,
        mono(8.0),
        look.faint,
      )
      |> ignore
    } else {
      draw_text_center(
        ui,
        chart.centre().x,
        chart.centre().y - 5.0,
        "collecting frames...",
        mono(9.0),
        look.faint,
      )
    }
  }
  let footer = "MODE " +
    mode_name(state.mode) +
    "  CH " +
    channel_name(state.channel) +
    "  ACTION " +
    state.last_action
  draw_text_in(
    ui,
    right.min.x,
    right.max.y - 13.0,
    footer,
    mono(8.5),
    look.muted,
    rect_of(right.min.x, right.max.y - 14.0, right.width(), 14.0),
  )
}

///|
fn draw_control(
  ui : @ctx.Ui,
  state : HomeState,
  body : @emath.Rect,
  now : Double,
  reduced : Bool,
) -> Unit {
  let gap = 14.0
  let two_cols = body.width() >= 300.0 && body.height() >= 150.0
  let col_w = if two_cols { (body.width() - gap) / 2.0 } else { body.width() }
  let phase = if reduced || !state.auto {
    0.35
  } else {
    (0.5 + 0.5 * @math.sin(now * 2.4)) * (0.4 + state.density * 0.6)
  }
  let left_block = fn(col : @ctx.Ui) {
    let (auto_v, _) = @widget.switch(col, state.auto, salt="h-auto")
    if auto_v != state.auto {
      state.auto = auto_v
      state.last_action = "auto " + (if auto_v { "on" } else { "hold" })
    }
    let (grid_v, _) = @widget.checkbox(col, "Show grid", state.grid)
    if grid_v != state.grid {
      state.grid = grid_v
      state.last_action = "grid " + grid_v.to_string()
    }
    let (guide_v, _) = @widget.checkbox(col, "Guides", state.guides)
    if guide_v != state.guides {
      state.guides = guide_v
      state.last_action = "guides " + guide_v.to_string()
    }
    ignore(
      col.horizontal(fn(row) {
        let labels = ["I", "II", "III"]
        for i in 0..<3 {
          let (_, resp) = @widget.radio(row, labels[i], state.mode == i)
          if resp.clicked {
            state.mode = i
            state.last_action = "mode " + labels[i]
          }
        }
      }),
    )
    let combo_w = @emath.clamp(col_w - 2.0, 110.0, 220.0)
    let (chosen, open, _) = @widget.combo(
      col,
      ["LOCAL", "FRAME"],
      state.channel,
      state.combo_open,
      width=combo_w,
      salt="h-channel",
    )
    if chosen != state.channel || open != state.combo_open {
      state.channel = chosen
      state.combo_open = open
      state.last_action = "channel " +
        channel_name(chosen) +
        (if open { " (open)" } else { "" })
    }
  }
  let right_block = fn(col : @ctx.Ui) {
    let (density_v, _) = @widget.slider(
      col,
      state.density,
      width=@emath.clamp(col_w - 2.0, 110.0, 240.0),
      salt="h-density",
    )
    if density_v != state.density {
      state.density = density_v
      state.last_action = "density " + fmt2(density_v)
    }
    let (drag_v, _) = @widget.drag_value(
      col,
      state.drag,
      low=-20.0,
      high=20.0,
      width=76.0,
      salt="h-drag",
    )
    if drag_v != state.drag {
      state.drag = drag_v
      state.last_action = "tune " + fmt2(drag_v)
    }
    let (name_v, edit_resp) = @widget.edit(
      col,
      state.name,
      hint="operator name",
      width=@emath.clamp(col_w - 2.0, 110.0, 240.0),
      salt="h-name",
    )
    if name_v != state.name {
      state.name = name_v
      state.last_action = "name " + name_v
    }
    state.editing = edit_resp.focused
    ignore(
      col.horizontal(fn(row) {
        if @widget.accent_button(row, "TRANSMIT").clicked {
          state.clicks = state.clicks + 1
          state.last_action = "transmit " +
            (if state.name == "" { "(nameless)" } else { state.name })
        }
        if @widget.quiet_button(row, "RESET").clicked {
          state.auto = true
          state.grid = true
          state.guides = false
          state.mode = 0
          state.density = 0.5
          state.drag = 4.0
          state.name = ""
          state.channel = 0
          state.combo_open = false
          state.last_action = "reset"
        }
      }),
    )
    @widget.progress(
      col,
      @emath.clamp(phase, 0.0, 1.0),
      width=@emath.clamp(col_w - 2.0, 110.0, 240.0),
      label="pulse",
    )
    |> ignore
  }
  let single_block = fn(col : @ctx.Ui) {
    let (auto_v, _) = @widget.switch(col, state.auto, salt="h-auto-s")
    if auto_v != state.auto {
      state.auto = auto_v
      state.last_action = "auto " + (if auto_v { "on" } else { "hold" })
    }
    ignore(
      col.horizontal(fn(row) {
        let (grid_v, _) = @widget.checkbox(row, "Show grid", state.grid)
        if grid_v != state.grid {
          state.grid = grid_v
          state.last_action = "grid " + grid_v.to_string()
        }
        let (guide_v, _) = @widget.checkbox(row, "Guides", state.guides)
        if guide_v != state.guides {
          state.guides = guide_v
          state.last_action = "guides " + guide_v.to_string()
        }
      }),
    )
    let (density_v, _) = @widget.slider(
      col,
      state.density,
      width=@emath.clamp(col_w - 2.0, 110.0, 240.0),
      salt="h-density-s",
    )
    if density_v != state.density {
      state.density = density_v
      state.last_action = "density " + fmt2(density_v)
    }
    let (name_v, edit_resp) = @widget.edit(
      col,
      state.name,
      hint="operator name",
      width=@emath.clamp(col_w - 2.0, 110.0, 240.0),
      salt="h-name-s",
    )
    if name_v != state.name {
      state.name = name_v
      state.last_action = "name " + name_v
    }
    state.editing = edit_resp.focused
    ignore(
      col.horizontal(fn(row) {
        if @widget.accent_button(row, "TRANSMIT").clicked {
          state.clicks = state.clicks + 1
          state.last_action = "transmit " + state.name
        }
        if @widget.quiet_button(row, "RESET").clicked {
          state.auto = true
          state.grid = true
          state.guides = false
          state.density = 0.5
          state.name = ""
          state.last_action = "reset"
        }
      }),
    )
  }
  if two_cols {
    let left_rect = rect_of(body.min.x, body.min.y, col_w, body.height())
    let right_rect = rect_of(
      body.min.x + col_w + gap,
      body.min.y,
      col_w,
      body.height(),
    )
    ignore(
      ui.region(@layout.top_down, left_rect, left_block, salt="h-col-left"),
    )
    ignore(
      ui.region(@layout.top_down, right_rect, right_block, salt="h-col-right"),
    )
  } else {
    ignore(ui.region(@layout.top_down, body, single_block, salt="h-col-single"))
  }
}

///|
/// Draw the home page's full-canvas operations desk.
pub fn draw_home(
  ui : @ctx.Ui,
  state : HomeState,
  width : Double,
  height : Double,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  let pad = if width < 720.0 { 12.0 } else { 22.0 }
  draw_grid(ui, rect_of(0.0, 0.0, width, height), 60.0, fade(look.rule, 0.22))
  let strip_y = pad - 4.0
  draw_text(
    ui,
    pad,
    strip_y,
    "MOONEGUI // OPERATIONS DESK",
    mono(9.5),
    look.accent,
  )
  |> ignore
  if width >= 560.0 {
    draw_text(
      ui,
      pad + 196.0,
      strip_y,
      "ONE FRAME = ONE FUNCTION OF STATE",
      mono(9.5),
      look.muted,
    )
    |> ignore
  }
  let clock = if reduced {
    "FRAME " + state.frames.to_string()
  } else {
    "T+" + fmt2(now) + "s  FRAME " + state.frames.to_string()
  }
  draw_text_right(ui, width - pad, strip_y, clock, mono(9.5), look.muted)
  ui
  .painter()
  .line(
    { x: pad, y: strip_y + 18.0, },
    { x: width - pad, y: strip_y + 18.0, },
    @paint.Stroke::new(1.0, look.rule),
  )
  let top = strip_y + 28.0
  let area = rect_of(pad, top, width - pad * 2.0, height - top - pad)
  let gap = if width < 720.0 { 12.0 } else { 14.0 }
  let (telemetry, control, dock, machine) = if width >= 720.0 {
    let left_w = (area.width() - gap) * 0.52
    let right_w = area.width() - gap - left_w
    let row1 = (area.height() - gap) * 0.435
    let row2 = area.height() - gap - row1
    (
      rect_of(area.min.x, area.min.y, left_w, row1),
      rect_of(area.min.x + left_w + gap, area.min.y, right_w, row1),
      rect_of(area.min.x, area.min.y + row1 + gap, left_w, row2),
      rect_of(area.min.x + left_w + gap, area.min.y + row1 + gap, right_w, row2),
    )
  } else {
    let usable = if area.height() < 860.0 { 860.0 } else { area.height() }
    let unit = (usable - gap * 3.0) / 100.0
    let t = rect_of(area.min.x, area.min.y, area.width(), unit * 22.0)
    let c = rect_of(area.min.x, t.max.y + gap, area.width(), unit * 25.0)
    let m = rect_of(area.min.x, c.max.y + gap, area.width(), unit * 28.0)
    let d = rect_of(area.min.x, m.max.y + gap, area.width(), unit * 25.0)
    (t, c, d, m)
  }
  let t_body = draw_panel(
    ui, telemetry, look, "01", "TELEMETRY", "BI / FRAME METRICS",
  )
  draw_telemetry(ui, state, t_body, look)
  let c_body = draw_panel(
    ui, control, look, "02", "CONTROL SURFACE", "FORM / DIRECT CALLS",
  )
  draw_control(ui, state, c_body, now, reduced)
  let d_body = draw_panel(
    ui, dock, look, "03", "WIDGET DOCK", "VIEW TREE / INTERP",
  )
  let status_h = 18.0
  let d_view = rect_of(
    d_body.min.x,
    d_body.min.y,
    d_body.width(),
    d_body.height() - status_h,
  )
  let view = dock_view(state, d_body.width())
  let clipped = d_view.shrink(1.0)
  ui.cell(
    ui.next_id("home-dock"),
    d_view,
    fn(sub) { state.interp.show_at(sub, d_view, [view]) },
    clip=clipped,
  )
  for event in state.interp.events() {
    dock_apply_event(state, event)
  }
  state.rebuilt = state.interp.rebuilt()
  state.reused = state.interp.reused()
  draw_text_in(
    ui,
    d_body.min.x,
    d_body.max.y - 14.0,
    "EVENT  " + state.last_action,
    mono(9.0),
    look.muted,
    rect_of(d_body.min.x, d_body.max.y - 15.0, d_body.width() - 150.0, 14.0),
  )
  draw_text_right(
    ui,
    d_body.max.x,
    d_body.max.y - 14.0,
    "REBUILT " +
    state.rebuilt.to_string() +
    " / REUSED " +
    state.reused.to_string(),
    mono(9.0),
    look.accent,
  )
  let m_body = draw_panel(
    ui, machine, look, "04", "TYPEWRITER LINK", "KEY + POINTER EVENTS",
  )
  let compact = m_body.width() < 360.0 || m_body.height() < 250.0
  draw_typewriter(ui, m_body, look, state.tw, now, compact)
  ignore(dt)
}
