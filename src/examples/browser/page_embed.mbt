// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The home operations desk drawn inside an arbitrary slot of the page
/// canvas: the same widgets, telemetry, dock and typewriter link as the
/// standalone scene, translated to the slot origin.
fn draw_home_in(
  ui : @ctx.Ui,
  state : HomeState,
  slot : @emath.Rect,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  let width = slot.width()
  let height = slot.height()
  let ox = slot.min.x
  let oy = slot.min.y
  let pad = if width < 720.0 { 12.0 } else { 22.0 }
  draw_grid(ui, rect_of(ox, oy, width, height), 60.0, fade(look.rule, 0.22))
  let strip_y = oy + pad - 4.0
  draw_text(
    ui,
    ox + pad,
    strip_y,
    "MOONEGUI // OPERATIONS DESK",
    mono(9.5),
    look.accent,
  )
  |> ignore
  if width >= 560.0 {
    draw_text(
      ui,
      ox + pad + 196.0,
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
  draw_text_right(ui, ox + width - pad, strip_y, clock, mono(9.5), look.muted)
  ui
  .painter()
  .line(
    { x: ox + pad, y: strip_y + 18.0, },
    { x: ox + width - pad, y: strip_y + 18.0, },
    @paint.Stroke::new(1.0, look.rule),
  )
  let top = strip_y + 28.0
  let area = rect_of(ox + pad, top, width - pad * 2.0, oy + height - top - pad)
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

///|
/// The typewriter exhibit drawn within a given outer rectangle.
fn draw_typewriter_in(
  ui : @ctx.Ui,
  desk : TypewriterDesk,
  outer : @emath.Rect,
  look : Look,
  now : Double,
) -> Unit {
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
/// The widget wall drawn within a given outer rectangle.
fn draw_wall_in(
  ui : @ctx.Ui,
  state : WallState,
  outer : @emath.Rect,
  look : Look,
  now : Double,
  reduced : Bool,
) -> Unit {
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

///|
/// The live preview panel drawn within a given outer rectangle.
fn draw_lab_in(
  ui : @ctx.Ui,
  lab : LabState,
  outer : @emath.Rect,
  look : Look,
) -> Unit {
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
  lab_rebuild(lab)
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
