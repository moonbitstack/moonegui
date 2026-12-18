// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// One character struck onto the paper.
struct Striken {
  ch : String
  born : Double
}

///|
/// The typewriter's state: what has been typed, which keys are physically held
/// down, and the eased position of the paper feed.
pub struct Typewriter {
  lines : Array[Array[Striken]]
  held_keys : Array[String]
  mut held_pointer : String?
  mut feed : Double
  mut feed_target : Double
  mut last_key : String
  mut last_press : Double
  mut total : Int32
  mut cols : Int32
  mut enter_t : Double
}

///|
pub fn Typewriter::new() -> Typewriter {
  {
    lines: [[]],
    held_keys: [],
    held_pointer: None,
    feed: 0.0,
    feed_target: 0.0,
    last_key: "",
    last_press: -10.0,
    total: 0,
    cols: 30,
    enter_t: -10.0,
  }
}

///|
pub fn Typewriter::reset(self : Typewriter) -> Unit {
  self.lines.clear()
  self.lines.push([])
  self.held_keys.clear()
  self.held_pointer = None
  self.feed = 0.0
  self.feed_target = 0.0
  self.last_key = ""
  self.total = 0
  self.enter_t = -10.0
}

///|
/// Put a welcome sheet on the platen so the desk is never empty on arrival.
pub fn Typewriter::seed(self : Typewriter, text : String) -> Unit {
  for i in 0..<text.length() {
    let ch = text[i].to_int().unsafe_to_char()
    if ch == '\n' {
      self.press("ENTER", 0.0)
    } else if ch == ' ' {
      self.press("SPACE", 0.0)
    } else {
      self.press(ch.to_string().to_upper(), 0.0)
    }
  }
  self.feed = self.feed_target
  self.last_key = ""
  self.held_keys.clear()
  self.held_pointer = None
  self.total = 0
}

///|
fn drop_key(keys : Array[String], label : String) -> Unit {
  for i in 0..<keys.length() {
    if keys[i] == label {
      keys.remove(i) |> ignore
      return
    }
  }
}

///|
fn key_label_of(ch : Char) -> String {
  ch.to_string().to_upper()
}

///|
/// Strike a key: append its character, erase, or start a new line.
pub fn Typewriter::press(
  self : Typewriter,
  label : String,
  now : Double,
) -> Unit {
  let cols = if self.cols < 8 { 8 } else { self.cols }
  self.last_key = label
  self.last_press = now
  if label == "DEL" {
    match self.lines.length() {
      0 => ()
      n => {
        let line = self.lines[n - 1]
        if line.length() > 0 {
          line.pop() |> ignore
        } else if n > 1 {
          self.lines.pop() |> ignore
          self.feed_target = (self.lines.length() - 1).to_double()
        }
      }
    }
    return
  }
  if label == "ENTER" {
    self.lines.push([])
    self.enter_t = now
  } else {
    let text = if label == "SPACE" { " " } else { label }
    if text.length() > 0 {
      let n = self.lines.length()
      let last = self.lines[n - 1]
      if last.length() >= cols {
        self.lines.push([])
      }
      let target = self.lines[self.lines.length() - 1]
      target.push({ ch: text, born: now, })
      self.total = self.total + 1
    }
  }
  if self.lines.length() > 80 {
    self.lines.remove(0) |> ignore
  }
  self.feed_target = (self.lines.length() - 1).to_double()
  if self.feed_target < 0.0 {
    self.feed_target = 0.0
  }
}

///|
/// Keep the paper feed easing toward the newest line.
pub fn Typewriter::advance(
  self : Typewriter,
  dt : Double,
  reduced : Bool,
) -> Unit {
  if reduced {
    self.feed = self.feed_target
  } else if dt > 0.0 {
    let k = @emath.clamp(dt * 11.0, 0.0, 1.0)
    self.feed = self.feed + (self.feed_target - self.feed) * k
  }
}

///|
/// Fold the frame's raw events into keys held down and printed characters.
pub fn Typewriter::on_events(
  self : Typewriter,
  events : Array[@spec.Event],
  now : Double,
) -> Unit {
  for event in events {
    match event {
      @spec.Event::KeyDown(key~, mods~, repeat~) => {
        if mods.ctrl || mods.alt {
          continue
        }
        let label = match key {
          @spec.Key::Char(ch) => key_label_of(ch)
          @spec.Key::Space => "SPACE"
          @spec.Key::Enter => "ENTER"
          @spec.Key::Backspace => "DEL"
          _ => ""
        }
        if label != "" {
          if !repeat {
            if !self.held_keys.contains(label) {
              self.held_keys.push(label)
            }
            self.press(label, now)
          } else if !self.held_keys.contains(label) {
            self.held_keys.push(label)
          }
        }
      }
      @spec.Event::KeyUp(key~, ..) => {
        let label = match key {
          @spec.Key::Char(ch) => key_label_of(ch)
          @spec.Key::Space => "SPACE"
          @spec.Key::Enter => "ENTER"
          @spec.Key::Backspace => "DEL"
          _ => ""
        }
        if label != "" {
          drop_key(self.held_keys, label)
        }
      }
      @spec.Event::Focus(false) => {
        self.held_keys.clear()
        self.held_pointer = None
      }
      _ => ()
    }
  }
}

///|
/// Drop the pointer-held key once the primary button is no longer down.
pub fn Typewriter::settle_pointer(self : Typewriter, down : Bool) -> Unit {
  if !down {
    self.held_pointer = None
  }
}

///|
priv struct KeyCap {
  label : String
  rect : @emath.Rect
}

///|
fn key_rows() -> Array[Array[String]] {
  [
    ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
    ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
    ["A", "S", "D", "F", "G", "H", "J", "K", "L"],
    ["Z", "X", "C", "V", "B", "N", "M"],
  ]
}

///|
fn layout_keys(rect : @emath.Rect, compact : Bool) -> Array[KeyCap] {
  let out : Array[KeyCap] = []
  let rows = key_rows()
  let pad = 6.0
  let gap = 3.0
  let row_count = if compact { 4 } else { 5 }
  let kh = @emath.clamp(
    (rect.height() - pad * 2.0 - gap * (row_count - 1).to_double()) /
    row_count.to_double(),
    14.0,
    40.0,
  )
  let width_key = (rect.width() - pad * 2.0 - gap * 9.0) / 10.0
  let kw = if width_key < kh { width_key } else { kh }
  let gap_v = gap
  let mut y = rect.min.y +
    (
      rect.height() -
      (kh * row_count.to_double() + gap_v * (row_count - 1).to_double())
    ) /
    2.0
  for row in rows {
    let mut row_w = 0.0
    for i in 0..<row.length() {
      let w = if compact && i >= 7 { kw * 0.9 } else { kw }
      row_w += w + gap
    }
    row_w -= gap
    if row_w > rect.width() - pad * 2.0 {
      let shrink = (rect.width() - pad * 2.0) / row_w
      let kw2 = kw * shrink
      let mut x = rect.min.x + pad
      for label in row {
        out.push({ label, rect: rect_of(x, y, kw2, kh * shrink), })
        x += kw2 + gap
      }
      y += kh * shrink + gap_v
      continue
    }
    let mut x = rect.min.x + (rect.width() - row_w) / 2.0
    for i in 0..<row.length() {
      let label = row[i]
      let w = if compact && i >= 7 { kw * 0.9 } else { kw }
      out.push({ label, rect: rect_of(x, y, w, kh), })
      x += w + gap
    }
    y += kh + gap_v
  }
  // Bottom row: delete, space bar and return.
  let y_bottom = y
  if compact {
    let bw = (rect.width() - pad * 2.0 - gap * 2.0) / 3.0
    out.push({
      label: "DEL",
      rect: rect_of(rect.min.x + pad, y_bottom, bw, kh),
    })
    out.push({
      label: "SPACE",
      rect: rect_of(rect.min.x + pad + bw + gap, y_bottom, bw * 1.1, kh),
    })
    out.push({
      label: "ENTER",
      rect: rect_of(
        rect.min.x + pad + bw * 2.1 + gap * 2.0,
        y_bottom,
        bw * 0.9,
        kh,
      ),
    })
  } else {
    let del_w = kw * 1.45
    let ent_w = kw * 1.75
    let space_w = rect.width() - pad * 2.0 - del_w - ent_w - gap * 2.0
    out.push({
      label: "DEL",
      rect: rect_of(rect.min.x + pad, y_bottom, del_w, kh),
    })
    out.push({
      label: "SPACE",
      rect: rect_of(rect.min.x + pad + del_w + gap, y_bottom, space_w, kh),
    })
    out.push({
      label: "ENTER",
      rect: rect_of(
        rect.min.x + pad + del_w + gap + space_w + gap,
        y_bottom,
        ent_w,
        kh,
      ),
    })
  }
  out
}

///|
/// The full typewriter: a paper roll feeding a sheet over the platen, a cast
/// machine body, and a clickable keyboard whose keys stay down while held by a
/// pointer or by the physical keyboard.
pub fn draw_typewriter(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  look : Look,
  tw : Typewriter,
  now : Double,
  compact : Bool,
) -> Unit {
  let p = ui.painter()
  if rect.width() < 120.0 || rect.height() < 120.0 {
    return
  }
  let paper_h = rect.height() * (if compact { 0.54 } else { 0.57 })
  let platen_y = rect.min.y + paper_h
  let paper_w = @emath.clamp(
    rect.width() * (if compact { 0.66 } else { 0.58 }),
    150.0,
    360.0,
  )
  let paper_x = rect.centre().x - paper_w / 2.0
  let roll_h = if compact { 12.0 } else { 16.0 }
  let roll_y = rect.min.y
  let sheet = rect_of(
    paper_x,
    roll_y + roll_h * 0.55,
    paper_w,
    platen_y - roll_y - roll_h * 0.55,
  )

  // Machine body behind the paper.
  let body_top = platen_y - 4.0
  let body = rect_of(rect.min.x, body_top, rect.width(), rect.max.y - body_top)
  p.rect(
    body.translate({ x: 3.0, y: 4.0, }),
    fill=look.shadow,
    corner=@paint.Corner::same(8.0),
  )
  p.rect(
    body,
    fill=look.panel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(8.0),
  )
  p.rect(
    rect_of(body.min.x + 1.0, body.min.y + 1.0, body.width() - 2.0, 3.0),
    fill=fade(look.ink, 0.08),
  )
  // Paper sheet.
  p.rect(
    sheet.translate({ x: 3.0, y: 3.0, }),
    fill=look.shadow,
    corner=@paint.Corner::same(1.0),
  )
  p.rect(
    sheet,
    fill=look.paper,
    stroke=@paint.Stroke::new(1.0, fade(look.ink, 0.18)),
    corner=@paint.Corner::same(1.0),
  )
  // Margin rules on the sheet.
  let margin = 22.0
  p.line(
    { x: sheet.min.x + margin, y: sheet.min.y + 4.0, },
    { x: sheet.min.x + margin, y: sheet.max.y - 2.0, },
    @paint.Stroke::new(1.0, fade(@paint.Color::rgb(190, 120, 100), 0.45)),
  )
  let font = mono(if compact { 12.0 } else { 14.0 })
  let char_w = text_width(ui, "M", font) + 0.4
  let line_h = if compact { 15.0 } else { 18.0 }
  let inner_w = sheet.width() - margin - 14.0
  let cols = (inner_w / char_w).to_int()
  tw.cols = if cols < 8 { 8 } else { cols }
  let sheet_clip = rect_of(
    sheet.min.x + 1.0,
    sheet.min.y + 1.0,
    sheet.width() - 2.0,
    sheet.height() - 2.0,
  )
  let inner = ui.painter().sub(sheet_clip)
  let line_count = tw.lines.length()
  let extra = (tw.feed_target - tw.feed) * line_h
  let base_y = sheet.max.y - line_h - 8.0
  for i in 0..<line_count {
    let line = tw.lines[i]
    let y = base_y - (line_count - 1 - i).to_double() * line_h + extra
    if y < sheet.min.y - line_h || y > sheet.max.y + line_h {
      continue
    }
    let chars : Array[Striken] = line
    for j, item in chars {
      let x = sheet.min.x + margin + 5.0 + j.to_double() * char_w
      let age = now - item.born
      if age >= 0.0 && age < 0.32 {
        let t = age / 0.32
        let dy = -5.0 * (1.0 - t) * (1.0 - t)
        let g = galley_of(ui, item.ch, font)
        inner.galley({ x, y: y + dy, }, g, fade(look.accent, 1.0))
        let ring = @emath.Rect::of({ x: x - 2.0, y: y - 1.0, }, {
          x: x + char_w + 1.0,
          y: y + line_h - 1.0,
        })
        inner.rect(
          ring,
          stroke=@paint.Stroke::new(1.0, fade(look.accent, (1.0 - t) * 0.8)),
        )
      } else {
        let g = galley_of(ui, item.ch, font)
        inner.galley({ x, y, }, g, look.paper_ink)
      }
    }
  }
  // Paper roll above the sheet, with feed marks that turn as the paper moves.
  let roll_rect = rect_of(paper_x - 12.0, roll_y, paper_w + 24.0, roll_h)
  p.rect(
    roll_rect.translate({ x: 2.0, y: 2.0, }),
    fill=look.shadow,
    corner=@paint.Corner::same(roll_h / 2.0),
  )
  p.rect(
    roll_rect,
    fill=look.paper,
    stroke=@paint.Stroke::new(1.0, fade(look.ink, 0.25)),
    corner=@paint.Corner::same(roll_h / 2.0),
  )
  p.circle(
    { x: roll_rect.max.x, y: roll_rect.centre().y, },
    roll_h * 0.42,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
  )
  p.circle(
    { x: roll_rect.min.x, y: roll_rect.centre().y, },
    roll_h * 0.42,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
  )
  let mut mark = tw.feed * 14.0 % 14.0
  let roll_inner = ui
    .painter()
    .sub(
      rect_of(
        roll_rect.min.x + 10.0,
        roll_rect.min.y + 2.0,
        roll_rect.width() - 20.0,
        roll_rect.height() - 4.0,
      ),
    )
  while mark < roll_rect.width() - 24.0 {
    let mx = roll_rect.min.x + 12.0 + mark
    roll_inner.line(
      { x: mx, y: roll_rect.min.y + 2.0, },
      { x: mx - 4.0, y: roll_rect.max.y - 2.0, },
      @paint.Stroke::new(1.0, fade(look.ink, 0.14)),
    )
    mark += 14.0
  }
  // Platen roller between paper and body.
  let platen = rect_of(
    rect.min.x + 14.0,
    platen_y - 7.0,
    rect.width() - 28.0,
    14.0,
  )
  p.rect(
    platen,
    fill=if look.dark {
      @paint.Color::rgb(58, 66, 62)
    } else {
      @paint.Color::rgb(66, 62, 52)
    },
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(7.0),
  )
  p.line(
    { x: platen.min.x + 8.0, y: platen.min.y + 3.0, },
    { x: platen.max.x - 8.0, y: platen.min.y + 3.0, },
    @paint.Stroke::new(1.0, fade(look.ink, 0.16)),
  )
  p.circle(
    { x: platen.min.x - 6.0, y: platen.centre().y, },
    6.0,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
  )
  p.circle(
    { x: platen.max.x + 6.0, y: platen.centre().y, },
    6.0,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
  )
  // Label plate.
  draw_text(
    ui,
    body.min.x + 16.0,
    body.min.y + 11.0,
    if compact {
      "MODEL 01 / COMPACT"
    } else {
      "MOONEGUI 01 - INSTANT FRAME TYPEWRITER"
    },
    mono(9.0),
    look.muted,
  )
  |> ignore
  // Held key readout on the right of the label plate.
  if tw.last_key != "" {
    draw_text_right(
      ui,
      body.max.x - 16.0,
      body.min.y + 11.0,
      "STRIKE " + tw.last_key,
      mono(9.0),
      if now - tw.last_press < 0.6 {
        look.accent
      } else {
        look.muted
      },
    )
  }
  // Keyboard.
  let kb_top = body.min.y + 24.0
  let key_area = rect_of(
    body.min.x + 8.0,
    kb_top,
    body.width() - 16.0,
    body.max.y - kb_top - 10.0,
  )
  let keys = layout_keys(key_area, compact)
  for key in keys {
    let held_kb = tw.held_keys.contains(key.label)
    let resp = hit_rect(ui, key.rect, "tw-key-" + key.label, @hit.click)
    if resp.pressed {
      if tw.held_pointer != Some(key.label) {
        tw.held_pointer = Some(key.label)
        tw.press(key.label, now)
      }
    }
    let held = held_kb || tw.held_pointer == Some(key.label) || resp.pressed
    let shown_label = if key.label == "SPACE" { "SPACE" } else { key.label }
    draw_key(ui, key.rect, look, shown_label, held, resp.hovered)
  }
  // A small dial / status lamp on the body edge.
  let lamp : @emath.Vec2 = { x: body.max.x - 14.0, y: body.min.y + 15.0, }
  let pulsing = if now - tw.last_press < 0.35 { 1.0 } else { 0.35 }
  p.circle(lamp, 2.5, fill=fade(look.accent, pulsing))
}
