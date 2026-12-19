// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// State shared by the four chrome surfaces the engine draws: the top
/// instrument strip, the environment panel, the footer sheet and the overlay
/// scroll rail. The page feeds it a single tab-separated line per change and
/// executes the actions the controls queue.
pub struct ChromeState {
  mut lang : String
  mut page : String
  mut mode : String
  mut env_open : Bool
  mut prev_env_open : Bool
  mut tz_index : Int32
  mut tz_count : Int32
  mut tz_label : String
  mut clock : String
  mut version : String
  mut packages : String
  mut decls : String
  mut scrolled : Bool
  mut zones : Array[String]
  mut env_scroll : Int32
  mut hot : Bool
  mut rail_scroll : Double
  mut rail_total : Double
  mut rail_view : Double
  mut rail_drag : Bool
  mut rail_hover : Bool
  mut rail_alpha : Double
  actions : Array[String]
}

///|
pub fn ChromeState::new() -> ChromeState {
  {
    lang: "en",
    page: "index.html",
    mode: "system",
    env_open: false,
    prev_env_open: false,
    tz_index: 0,
    tz_count: 0,
    tz_label: "UTC",
    clock: "--:--",
    version: "",
    packages: "",
    decls: "",
    scrolled: false,
    zones: [],
    env_scroll: 0,
    hot: false,
    rail_scroll: 0.0,
    rail_total: 0.0,
    rail_view: 0.0,
    rail_drag: false,
    rail_hover: false,
    rail_alpha: 0.0,
    actions: [],
  }
}

///|
fn tab_fields(line : String) -> Array[String] {
  let out : Array[String] = []
  let n = line.length()
  let mut start = 0
  for i in 0..<n {
    if line[i].to_int() == 9 {
      out.push(line[start:i].to_owned())
      start = i + 1
    }
  }
  if n > start {
    out.push(line[start:n].to_owned())
  }
  out
}

///|
fn field_at(fields : Array[String], at : Int32) -> String {
  if at < fields.length() {
    fields[at]
  } else {
    ""
  }
}

///|
fn int_field(fields : Array[String], at : Int32) -> Int32 {
  if at < fields.length() {
    @string.parse_int(fields[at]) catch {
      _ => 0
    }
  } else {
    0
  }
}

///|
const ENV_ROWS : Int32 = 9

///|
fn ChromeState::max_env_scroll(self : ChromeState) -> Int32 {
  let m = self.zones.length() - ENV_ROWS
  if m > 0 {
    m
  } else {
    0
  }
}

///|
fn ChromeState::reveal_tz(
  self : ChromeState,
  index : Int32,
  centre : Bool,
) -> Unit {
  let target = if centre { index - ENV_ROWS / 2 } else { index }
  let clamped = if target < 0 {
    0
  } else if target > self.max_env_scroll() {
    self.max_env_scroll()
  } else {
    target
  }
  self.env_scroll = clamped
}

///|
pub fn ChromeState::set_line(self : ChromeState, line : String) -> Unit {
  let f = tab_fields(line)
  self.page = field_at(f, 0)
  self.lang = if field_at(f, 1) == "zh" { "zh" } else { "en" }
  self.mode = field_at(f, 2)
  let open_now = field_at(f, 3) == "1"
  let idx = int_field(f, 4)
  self.tz_count = int_field(f, 5)
  self.tz_label = field_at(f, 6)
  self.clock = field_at(f, 7)
  self.version = field_at(f, 8)
  self.packages = field_at(f, 9)
  self.decls = field_at(f, 10)
  self.scrolled = field_at(f, 11) == "1"
  if open_now && !self.prev_env_open {
    self.reveal_tz(idx, true)
  }
  if idx >= 0 && idx < self.zones.length() {
    let first = self.env_scroll
    let last = self.env_scroll + ENV_ROWS - 1
    if idx < first || idx > last {
      self.reveal_tz(idx, false)
    }
  }
  self.tz_index = idx
  self.env_open = open_now
  self.prev_env_open = open_now
}

///|
pub fn ChromeState::set_zones(self : ChromeState, text : String) -> Unit {
  let out : Array[String] = []
  let n = text.length()
  let mut start = 0
  for i in 0..<n {
    if text[i].to_int() == 10 {
      if i > start {
        out.push(text[start:i].to_owned())
      }
      start = i + 1
    }
  }
  if n > start {
    out.push(text[start:n].to_owned())
  }
  self.zones = out
  if self.tz_index >= out.length() {
    self.tz_index = 0
  }
  self.reveal_tz(self.tz_index, self.env_open)
}

///|
pub fn ChromeState::set_rail(
  self : ChromeState,
  scroll : Double,
  total : Double,
  view : Double,
  drag : Bool,
  hover : Bool,
) -> Unit {
  self.rail_scroll = scroll
  self.rail_total = total
  self.rail_view = view
  self.rail_drag = drag
  self.rail_hover = hover
}

///|
pub fn ChromeState::push(self : ChromeState, action : String) -> Unit {
  self.actions.push(action)
}

///|
pub fn ChromeState::take(self : ChromeState) -> String {
  if self.actions.length() == 0 {
    return ""
  }
  let joined = self.actions.join("\n")
  self.actions.clear()
  joined
}

// ---------------------------------------------------------------------------
// Shared drawing helpers
// ---------------------------------------------------------------------------

///|
let mark_vermilion : @paint.Color = @paint.Color::rgb(255, 91, 46)

///|
let mark_gold : @paint.Color = @paint.Color::rgb(239, 176, 60)

///|
let mark_teal : @paint.Color = @paint.Color::rgb(35, 169, 154)

///|
let mark_bar : @paint.Color = @paint.Color::rgb(232, 83, 42)

///|
fn accent_ink(look : Look) -> @paint.Color {
  if look.dark {
    @paint.Color::rgb(22, 13, 9)
  } else {
    @paint.Color::rgb(255, 247, 239)
  }
}

///|
fn footer_ground(look : Look) -> @paint.Color {
  if look.dark {
    @paint.Color::rgb(18, 24, 24)
  } else {
    @paint.Color::rgb(247, 243, 235)
  }
}

///|
fn strong_line(look : Look) -> @paint.Stroke {
  @paint.Stroke::new(1.0, fade(look.ink, 0.36))
}

///|
fn mark_frame_color(t : Double) -> @paint.Color {
  if t < 0.52 {
    @paint.Color::lerp(mark_vermilion, mark_gold, t / 0.52)
  } else {
    @paint.Color::lerp(mark_gold, mark_teal, (t - 0.52) / 0.48)
  }
}

///|
fn push_mark_point(pts : Array[@emath.Vec2], x : Double, y : Double) -> Unit {
  pts.push({ x, y, })
}

///|
/// The interface-frame mark: a hollow rounded screen with an open gradient
/// stroke and a detached capsule baseline beneath it. The silhouette follows
/// the 64-unit master artwork scaled into the given square, and the page shows
/// through the open centre.
fn draw_mark(ui : @ctx.Ui, rect : @emath.Rect, _look : Look) -> Unit {
  let s = rect.width() / 64.0
  let ox = rect.min.x
  let oy = rect.min.y
  let x = ox + 9.5 * s
  let y = oy + 9.5 * s
  let w = 45.0 * s
  let h = 36.5 * s
  let r = 8.6 * s
  let half_pi = 1.5707963268
  let pts : Array[@emath.Vec2] = []
  // Top edge.
  for i in 0..<=4 {
    push_mark_point(pts, x + r + (w - 2.0 * r) * i.to_double() / 4.0, y)
  }
  // Top-right corner.
  for i in 1..<=4 {
    let a = -half_pi + half_pi * i.to_double() / 4.0
    push_mark_point(pts, x + w - r + @math.cos(a) * r, y + r + @math.sin(a) * r)
  }
  // Right edge.
  for i in 1..<=4 {
    push_mark_point(pts, x + w, y + r + (h - 2.0 * r) * i.to_double() / 4.0)
  }
  // Bottom-right corner.
  for i in 1..<=4 {
    let a = half_pi * i.to_double() / 4.0
    push_mark_point(
      pts,
      x + w - r + @math.cos(a) * r,
      y + h - r + @math.sin(a) * r,
    )
  }
  // Bottom edge, right to left.
  for i in 1..<=4 {
    push_mark_point(pts, x + w - r - (w - 2.0 * r) * i.to_double() / 4.0, y + h)
  }
  // Bottom-left corner.
  for i in 1..<=4 {
    let a = half_pi + half_pi * i.to_double() / 4.0
    push_mark_point(pts, x + r + @math.cos(a) * r, y + h - r + @math.sin(a) * r)
  }
  // Left edge, bottom to top.
  for i in 1..<=4 {
    push_mark_point(pts, x, y + h - r - (h - 2.0 * r) * i.to_double() / 4.0)
  }
  // Top-left corner.
  for i in 1..<=4 {
    let a = 2.0 * half_pi + half_pi * i.to_double() / 4.0
    push_mark_point(pts, x + r + @math.cos(a) * r, y + r + @math.sin(a) * r)
  }
  // Each short perimeter segment carries the diagonal gradient colour sampled
  // at its midpoint, approximating the SVG linearGradient stroke with shapes.
  let n = pts.length()
  let stroke_w = 4.8 * s
  let gradient_span = 46.0 * 46.0 + 38.0 * 38.0
  for i in 0..<n {
    let a = pts[i]
    let b = pts[(i + 1) % n]
    let dx = b.x - a.x
    let dy = b.y - a.y
    if dx * dx + dy * dy > 0.0001 {
      let mx = ((a.x + b.x) / 2.0 - ox) / s
      let my = ((a.y + b.y) / 2.0 - oy) / s
      let proj = ((mx - 9.0) * 46.0 + (my - 9.0) * 38.0) / gradient_span
      let t = @emath.clamp(proj, 0.0, 1.0)
      ui.painter().line(a, b, @paint.Stroke::new(stroke_w, mark_frame_color(t)))
    }
  }
  // Detached baseline capsule.
  ui
  .painter()
  .rect(
    rect_of(ox + 11.8 * s, oy + 51.0 * s, 40.4 * s, 4.8 * s),
    fill=mark_bar,
    corner=@paint.Corner::same(2.4 * s),
  )
}

///|
fn draw_wordmark(
  ui : @ctx.Ui,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  color : @paint.Color,
) -> Double {
  let font = sans(size)
  draw_text(ui, x, y, text, font, color) |> ignore
  draw_text(ui, x + 0.35, y, text, font, color) |> ignore
  text_width(ui, text, font) + 0.35
}

///|
fn tracked_width(
  ui : @ctx.Ui,
  text : String,
  font : @paint.FontId,
  tracking : Double,
) -> Double {
  let mut w = 0.0
  let mut n = 0
  for ch in text {
    w += text_width(ui, ch.to_string(), font) + tracking
    n += 1
  }
  if n > 0 {
    w - tracking
  } else {
    0.0
  }
}

///|
fn draw_tracked(
  ui : @ctx.Ui,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
  tracking : Double,
) -> Double {
  let mut cx = x
  for ch in text {
    let s = ch.to_string()
    draw_text(ui, cx, y, s, font, color) |> ignore
    cx += text_width(ui, s, font) + tracking
  }
  cx - x
}

///|
fn join_chars(chars : Array[Char], start : Int32, end : Int32) -> String {
  let sb = StringBuilder()
  for i in start..<end {
    sb.write_char(chars[i])
  }
  sb.to_string()
}

///|
fn chars_width(
  ui : @ctx.Ui,
  chars : Array[Char],
  start : Int32,
  end : Int32,
  font : @paint.FontId,
) -> Double {
  let mut w = 0.0
  for i in start..<end {
    w += text_width(ui, chars[i].to_string(), font)
  }
  w
}

///|
/// Greedy line breaking by measured width: prefers the last space on the line
/// and falls back to a character break for unspaced text such as Chinese.
fn wrap_text(
  ui : @ctx.Ui,
  text : String,
  font : @paint.FontId,
  max_w : Double,
) -> Array[String] {
  let out : Array[String] = []
  if text == "" {
    return out
  }
  let chars = text.to_array()
  let total = chars.length()
  let mut line_start = 0
  let mut line_w = 0.0
  let mut i = 0
  while i < total {
    let ch = chars[i]
    if ch == '\n' {
      out.push(join_chars(chars, line_start, i))
      i += 1
      line_start = i
      line_w = 0.0
      continue
    }
    let w = text_width(ui, ch.to_string(), font)
    if line_w + w > max_w && i > line_start {
      let mut br = -1
      let mut k = i - 1
      while k >= line_start {
        if chars[k] == ' ' {
          br = k
          break
        }
        k -= 1
      }
      if br <= line_start {
        br = i
        // Do not split an ASCII word across lines when wrapping CJK text:
        // back up to the start of the word if it fits on the next line.
        if ch.is_ascii_alphabetic() || ch.is_ascii_digit() {
          let mut k2 = i
          while k2 > line_start &&
                (
                  (
                    chars[k2 - 1].is_ascii_alphabetic() ||
                    chars[k2 - 1].is_ascii_digit()
                  ) ||
                  chars[k2 - 1] == '_' ||
                  chars[k2 - 1] == '-'
                ) {
            k2 -= 1
          }
          if k2 > line_start {
            br = k2
          }
        }
      }
      let mut end = br
      while end > line_start && chars[end - 1] == ' ' {
        end -= 1
      }
      out.push(join_chars(chars, line_start, end))
      let mut next = br
      while next < total && chars[next] == ' ' {
        next += 1
      }
      line_start = next
      line_w = chars_width(ui, chars, line_start, i, font)
    }
    line_w += w
    i += 1
  }
  if line_start < total {
    out.push(join_chars(chars, line_start, total))
  }
  out
}

///|
fn draw_gear(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  color : @paint.Color,
) -> Unit {
  let p = ui.painter()
  let stroke = @paint.Stroke::new(1.3, color)
  p.circle({ x: cx, y: cy, }, r * 0.36, stroke~)
  for i in 0..<8 {
    let a = i.to_double() * 0.785398
    let p0 : @emath.Vec2 = {
      x: cx + @math.cos(a) * r * 0.66,
      y: cy + @math.sin(a) * r * 0.66,
    }
    let p1 : @emath.Vec2 = {
      x: cx + @math.cos(a) * r,
      y: cy + @math.sin(a) * r,
    }
    p.line(p0, p1, stroke)
  }
}

///|
/// A small source-branch glyph for the repository link.
fn draw_branch(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  color : @paint.Color,
) -> Unit {
  let p = ui.painter()
  let stroke = @paint.Stroke::new(1.3, color)
  p.circle({ x: cx - r * 0.45, y: cy - r * 0.55, }, r * 0.26, stroke~)
  p.circle({ x: cx - r * 0.45, y: cy + r * 0.55, }, r * 0.26, stroke~)
  p.circle({ x: cx + r * 0.45, y: cy - r * 0.1, }, r * 0.26, stroke~)
  p.line(
    { x: cx - r * 0.45, y: cy - r * 0.3, },
    { x: cx - r * 0.45, y: cy + r * 0.3, },
    stroke,
  )
  let a : @emath.Vec2 = { x: cx - r * 0.45, y: cy - r * 0.55, }
  let b : @emath.Vec2 = { x: cx - r * 0.45, y: cy - r * 0.1, }
  let c : @emath.Vec2 = { x: cx + r * 0.45, y: cy - r * 0.1, }
  p.path([a, b, c], stroke~)
}

// ---------------------------------------------------------------------------
// Top instrument strip
// ---------------------------------------------------------------------------

///|
fn mode_short(lang : String, mode : String) -> String {
  let zh = lang == "zh"
  if mode == "light" {
    if zh {
      "浅色"
    } else {
      "LIGHT"
    }
  } else if mode == "dark" {
    if zh {
      "深色"
    } else {
      "DARK"
    }
  } else if mode == "scheduled" {
    if zh {
      "定时"
    } else {
      "SCHED"
    }
  } else if zh {
    "自动"
  } else {
    "AUTO"
  }
}

///|
fn draw_tool_body(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  look : Look,
  hovered : Bool,
  pressed : Bool,
  active : Bool,
) -> Unit {
  let p = ui.painter()
  let dx = if pressed { 1.0 } else if hovered { -1.0 } else { 0.0 }
  let dy = if pressed { 1.0 } else if hovered { -1.0 } else { 0.0 }
  let r = rect.translate({ x: dx, y: dy, })
  if !pressed {
    let off = if hovered { 3.0 } else { 2.0 }
    p.rect(r.translate({ x: off, y: off, }), fill=look.shadow)
  }
  let line = if active || pressed {
    look.accent
  } else if hovered {
    fade(look.ink, 0.48)
  } else {
    look.rule
  }
  p.rect(
    r,
    fill=if active { look.inset } else { look.panel },
    stroke=@paint.Stroke::new(1.0, line),
    corner=@paint.Corner::same(2.0),
  )
}

///|
pub fn draw_header(
  ui : @ctx.Ui,
  cz : ChromeState,
  width : Double,
  height : Double,
  look : Look,
) -> Unit {
  let p = ui.painter()
  p.rect(rect_of(0.0, 0.0, width, height), fill=look.bg)
  // A background hit so clicks on the strip are consumed here and not by the
  // page underneath; controls drawn later take precedence over it.
  let bg_resp = hit_rect(
    ui,
    rect_of(0.0, 0.0, width, height),
    "hdr-bg",
    @hit.click,
  )
  let narrow = width < 760.0
  let zh = cz.lang == "zh"
  let pad = @emath.clamp(width * 0.03, 14.0, 32.0)
  let row_h = if narrow { 56.0 } else { height }
  let mark = if narrow { 28.0 } else { 32.0 }
  let cy = row_h / 2.0
  let mut any_hit = false

  // Brand: mark, wordmark and tag line.
  draw_mark(ui, rect_of(pad, cy - mark / 2.0, mark, mark), look)
  let word_size = if narrow { 20.0 } else { 23.0 }
  let word_w = text_width(ui, "moonegui", sans(word_size)) + 0.35
  let word_x = pad + mark + (if narrow { 8.0 } else { 10.0 })
  let word_y = if narrow { cy - word_size * 0.58 } else { cy - 20.0 }
  draw_wordmark(ui, word_x, word_y, "moonegui", word_size, look.ink) |> ignore
  let mut tag_w = 0.0
  if !narrow && width >= 920.0 {
    let tag = if zh {
      "MOONBIT 即时模式界面"
    } else {
      "IMMEDIATE-MODE UI FOR MOONBIT"
    }
    tag_w = tracked_width(ui, tag, mono(8.2), 1.15) + 1.0
    draw_tracked(ui, word_x + 1.0, cy + 6.0, tag, mono(8.2), look.muted, 1.15)
    |> ignore
  }
  let content_w = if tag_w > word_w { tag_w } else { word_w }
  let brand_w = word_x + content_w - pad
  let brand_resp = hit_rect(
    ui,
    rect_of(pad - 2.0, cy - 20.0, brand_w + 4.0, 40.0),
    "hdr-brand",
    @hit.click,
  )
  if brand_resp.hovered {
    cz.hot = true
  }
  if brand_resp.clicked {
    any_hit = true
    if cz.page != "index.html" {
      cz.push("nav\tindex.html")
    }
  }

  // Section tabs.
  let nav_items : Array[(String, String, String, String)] = [
    ("01", "Home", "主页", "index.html"),
    ("02", "Guide", "指南", "guide.html"),
    ("03", "API", "API", "api.html"),
    ("04", "Showcase", "展示", "showcase.html"),
  ]
  let nav_font = mono(10.6)
  if narrow {
    let nav_y = row_h
    let nav_h = height - row_h
    let slot = (width - pad * 2.0) / 4.0
    for i, item in nav_items {
      let label = if zh { item.2 } else { item.1 }
      let lw = tracked_width(ui, label, nav_font, 0.9)
      let x = pad + i.to_double() * slot
      let tx = x + (slot - lw) / 2.0
      let ty = nav_y + (nav_h - 13.0) / 2.0 - 1.0
      let resp = hit_rect(
        ui,
        rect_of(x, nav_y, slot, nav_h),
        "hdr-nav-" + i.to_string(),
        @hit.click,
      )
      if resp.hovered {
        cz.hot = true
      }
      let current = cz.page == item.3
      if resp.clicked {
        any_hit = true
      }
      draw_tracked(
        ui,
        tx,
        ty,
        label,
        nav_font,
        if current || resp.hovered {
          look.ink
        } else {
          look.muted
        },
        0.9,
      )
      |> ignore
      if current {
        p.rect(rect_of(tx, height - 4.0, lw, 2.0), fill=look.accent)
      } else if resp.hovered {
        p.rect(rect_of(tx, height - 3.0, lw, 1.0), fill=fade(look.ink, 0.28))
      }
      if resp.clicked && !current {
        cz.push("nav\t" + item.3)
      }
    }
  } else {
    let mut nx = pad + brand_w + @emath.clamp(width * 0.032, 22.0, 46.0)
    for i, item in nav_items {
      let label = if zh { item.2 } else { item.1 }
      let num_w = tracked_width(ui, item.0, mono(8.5), 0.5)
      let label_w = tracked_width(ui, label, nav_font, 0.8)
      let item_w = num_w + 6.0 + label_w
      let r = rect_of(nx - 6.0, cy - 17.0, item_w + 12.0, 34.0)
      let resp = hit_rect(ui, r, "hdr-nav-" + i.to_string(), @hit.click)
      if resp.hovered {
        cz.hot = true
      }
      let current = cz.page == item.3
      if resp.clicked {
        any_hit = true
      }
      let ty = cy - 6.5
      if resp.hovered && !current {
        p.rect(r, fill=fade(look.ink, 0.05), corner=@paint.Corner::same(2.0))
      }
      draw_tracked(
        ui,
        nx,
        ty,
        item.0,
        mono(8.5),
        if current {
          look.accent
        } else {
          look.faint
        },
        0.5,
      )
      |> ignore
      draw_tracked(
        ui,
        nx + num_w + 6.0,
        ty - 0.5,
        label,
        nav_font,
        if current || resp.hovered {
          look.ink
        } else {
          look.muted
        },
        0.8,
      )
      |> ignore
      if current {
        p.rect(rect_of(nx - 2.0, cy + 9.0, item_w + 4.0, 2.0), fill=look.accent)
      }
      if resp.clicked && !current {
        cz.push("nav\t" + item.3)
      }
      nx += item_w + @emath.clamp(width * 0.014, 10.0, 18.0)
    }
  }

  // Tools on the right: environment, language, repository.
  let btn_h = if narrow { 28.0 } else { 30.0 }
  let show_env_word = width >= 520.0
  let env_word = if zh { "环境" } else { "ENV" }
  let mode_disp = mode_short(cz.lang, cz.mode)
  let word_font = mono(9.2)
  let mode_font = mono(9.2)
  let env_word_w = if show_env_word {
    tracked_width(ui, env_word, word_font, 0.7)
  } else {
    0.0
  }
  let mode_w = tracked_width(ui, mode_disp, mode_font, 0.5)
  let env_w = 8.0 +
    14.0 +
    5.0 +
    (if show_env_word { env_word_w + 5.0 } else { 0.0 }) +
    mode_w +
    8.0
  let lang_text = if zh { "EN" } else { "中文" }
  let lang_w = if narrow { 44.0 } else { 54.0 }
  let gh_w = btn_h
  let gap = if narrow { 5.0 } else { 6.0 }
  let total_tools = env_w + gap + lang_w + gap + gh_w
  let tools_x = width - pad - total_tools
  let top_y = cy - btn_h / 2.0

  // Environment button.
  let env_rect = rect_of(tools_x, top_y, env_w, btn_h)
  let env_resp = hit_rect(ui, env_rect, "hdr-env", @hit.click)
  if env_resp.hovered {
    cz.hot = true
  }
  if env_resp.clicked {
    any_hit = true
  }
  draw_tool_body(
    ui,
    env_rect,
    look,
    env_resp.hovered,
    env_resp.pressed,
    cz.env_open,
  )
  let odx = if env_resp.pressed {
    1.0
  } else if env_resp.hovered {
    -1.0
  } else {
    0.0
  }
  let ody = odx
  let ex = env_rect.min.x + odx
  let ey = env_rect.min.y + ody
  draw_gear(
    ui,
    ex + 8.0 + 7.0,
    ey + btn_h / 2.0,
    6.5,
    if cz.env_open {
      look.accent
    } else {
      look.ink
    },
  )
  let mut cx = ex + 8.0 + 14.0 + 5.0
  if show_env_word {
    draw_tracked(
      ui,
      cx,
      ey + btn_h / 2.0 - 5.5,
      env_word,
      word_font,
      look.ink,
      0.7,
    )
    |> ignore
    cx += env_word_w + 5.0
  }
  draw_tracked(
    ui,
    cx,
    ey + btn_h / 2.0 - 5.5,
    mode_disp,
    mode_font,
    look.accent,
    0.5,
  )
  |> ignore
  if env_resp.clicked {
    cz.push("env\ttoggle")
  }

  // Language button.
  let lang_x = tools_x + env_w + gap
  let lang_rect = rect_of(lang_x, top_y, lang_w, btn_h)
  let lang_resp = hit_rect(ui, lang_rect, "hdr-lang", @hit.click)
  if lang_resp.hovered {
    cz.hot = true
  }
  if lang_resp.clicked {
    any_hit = true
  }
  draw_tool_body(
    ui,
    lang_rect,
    look,
    lang_resp.hovered,
    lang_resp.pressed,
    false,
  )
  let ldx = if lang_resp.pressed {
    1.0
  } else if lang_resp.hovered {
    -1.0
  } else {
    0.0
  }
  let ldy = ldx
  let lt_font = mono(10.0)
  let lt_w = tracked_width(ui, lang_text, lt_font, 0.6)
  draw_tracked(
    ui,
    lang_rect.min.x + ldx + (lang_w - lt_w) / 2.0,
    lang_rect.min.y + ldy + btn_h / 2.0 - 6.0,
    lang_text,
    lt_font,
    look.ink,
    0.6,
  )
  |> ignore
  if lang_resp.clicked {
    cz.push("lang")
  }

  // Repository button.
  let gh_x = lang_x + lang_w + gap
  let gh_rect = rect_of(gh_x, top_y, gh_w, btn_h)
  let gh_resp = hit_rect(ui, gh_rect, "hdr-github", @hit.click)
  if gh_resp.hovered {
    cz.hot = true
  }
  if gh_resp.clicked {
    any_hit = true
  }
  draw_tool_body(ui, gh_rect, look, gh_resp.hovered, gh_resp.pressed, false)
  let gdx = if gh_resp.pressed {
    1.0
  } else if gh_resp.hovered {
    -1.0
  } else {
    0.0
  }
  let gdy = gdx
  draw_branch(
    ui,
    gh_rect.min.x + gdx + gh_w / 2.0,
    gh_rect.min.y + gdy + btn_h / 2.0,
    6.4,
    look.ink,
  )
  if gh_resp.clicked {
    cz.push("url\thttps://github.com/moonbitstack/moonegui")
  }

  // Clicking the strip away from any control dismisses the open panel.
  if cz.env_open && bg_resp.clicked {
    cz.push("env\tclose")
  }
  ignore(any_hit)

  p.rect(rect_of(0.0, height - 1.0, width, 1.0), fill=look.rule)
  if cz.scrolled {
    p.rect(rect_of(0.0, height - 3.0, width, 1.0), fill=fade(look.ink, 0.06))
  }
}

// ---------------------------------------------------------------------------
// Environment panel: four theme states and a scrollable IANA time zone list
// ---------------------------------------------------------------------------

///|
pub fn draw_env(
  ui : @ctx.Ui,
  cz : ChromeState,
  area : @emath.Rect,
  look : Look,
) -> Unit {
  let p = ui.painter()
  let panel = rect_of(
    area.min.x + 1.0,
    area.min.y + 1.0,
    area.width() - 8.0,
    area.height() - 8.0,
  )
  let zh = cz.lang == "zh"
  p.rect(panel.translate({ x: 5.0, y: 5.0, }), fill=look.shadow)
  p.rect(
    panel,
    fill=look.panel,
    stroke=strong_line(look),
    corner=@paint.Corner::same(2.0),
  )
  // Swallow clicks on the panel body; buttons and list rows drawn later win.
  let env_bg = hit_rect(
    ui,
    rect_of(panel.min.x, panel.min.y, panel.width(), panel.height()),
    "env-bg",
    @hit.click,
  )
  ignore(env_bg)
  let head_h = 30.0
  p.rect(
    rect_of(
      panel.min.x + 1.0,
      panel.min.y + 1.0,
      panel.width() - 2.0,
      head_h - 1.0,
    ),
    fill=look.inset,
    corner=@paint.Corner::same(1.5),
  )
  p.line(
    { x: panel.min.x, y: panel.min.y + head_h, },
    { x: panel.max.x, y: panel.min.y + head_h, },
    @paint.Stroke::new(1.0, look.rule),
  )
  let head_label = if zh { "显示环境" } else { "ENVIRONMENT" }
  draw_tracked(
    ui,
    panel.min.x + 11.0,
    panel.min.y + 9.5,
    head_label,
    mono(9.2),
    look.muted,
    1.0,
  )
  |> ignore
  draw_tracked(
    ui,
    panel.max.x - 11.0 - tracked_width(ui, "04-STATE", mono(9.0), 0.8),
    panel.min.y + 9.5,
    "04-STATE",
    mono(9.0),
    look.muted,
    0.8,
  )
  |> ignore

  // Theme mode buttons.
  let modes : Array[(String, String, String)] = [
    ("system", "AUTO", "自动"),
    ("light", "LIGHT", "浅色"),
    ("dark", "DARK", "深色"),
    ("scheduled", "SCHED", "定时"),
  ]
  let gx = panel.min.x + 10.0
  let gy = panel.min.y + head_h + 10.0
  let gap = 5.0
  let bw = (panel.width() - 20.0 - gap * 3.0) / 4.0
  let bh = 32.0
  for i, item in modes {
    let r = rect_of(gx + i.to_double() * (bw + gap), gy, bw, bh)
    let resp = hit_rect(ui, r, "env-mode-" + item.0, @hit.click)
    if resp.hovered {
      cz.hot = true
    }
    let selected = cz.mode == item.0
    if selected {
      p.rect(r, fill=look.accent, corner=@paint.Corner::same(2.0))
    } else {
      p.rect(
        r,
        fill=if resp.hovered { look.panel } else { look.inset },
        stroke=@paint.Stroke::new(
          1.0,
          if resp.hovered {
            fade(look.ink, 0.44)
          } else {
            look.rule
          },
        ),
        corner=@paint.Corner::same(2.0),
      )
    }
    let label = if zh { item.2 } else { item.1 }
    let f = mono(if zh { 9.6 } else { 8.8 })
    let lw = tracked_width(ui, label, f, 0.4)
    draw_tracked(
      ui,
      r.min.x + (r.width() - lw) / 2.0,
      r.min.y + (bh - 12.0) / 2.0,
      label,
      f,
      if selected {
        accent_ink(look)
      } else if resp.hovered {
        look.ink
      } else {
        look.muted
      },
      0.4,
    )
    |> ignore
    if resp.clicked {
      cz.push("mode\t" + item.0)
    }
  }

  // Current time zone label.
  let ty = gy + bh + 13.0
  draw_tracked(
    ui,
    panel.min.x + 11.0,
    ty,
    if zh {
      "时区"
    } else {
      "TIME ZONE"
    },
    mono(9.0),
    look.muted,
    0.9,
  )
  |> ignore
  let zone_label = if cz.tz_label == "" { "UTC" } else { cz.tz_label }
  let zf = mono(9.2)
  let shown_zone = @text.elide(
    ui.ctx().backend(),
    zone_label,
    zf,
    panel.width() * 0.56,
  )
  let sw = text_width(ui, shown_zone, zf)
  draw_text(ui, panel.max.x - 11.0 - sw, ty - 1.0, shown_zone, zf, look.ink)
  |> ignore

  // Scrollable zone list.
  let list_top = ty + 16.0
  let foot_h = 30.0
  let list_rect = rect_of(
    panel.min.x + 10.0,
    list_top,
    panel.width() - 20.0,
    panel.max.y - foot_h - 8.0 - list_top,
  )
  let row_h = 22.0
  let count = cz.zones.length()
  let max_scroll = if count > ENV_ROWS { count - ENV_ROWS } else { 0 }
  let sc = ui.ctx().input().scroll()
  if sc.y != 0.0 {
    match ui.ctx().input().pointer() {
      Some(pt) =>
        if list_rect.contains(pt) {
          let d = 0.0 - sc.y
          let mag = (d.abs() * 0.55).to_int()
          let step = if mag < 1 { 1 } else { mag }
          if d > 0.0 {
            cz.env_scroll = cz.env_scroll + step
          } else {
            cz.env_scroll = cz.env_scroll - step
          }
        }
      None => ()
    }
  }
  if cz.env_scroll < 0 {
    cz.env_scroll = 0
  }
  if cz.env_scroll > max_scroll {
    cz.env_scroll = max_scroll
  }
  p.rect(
    list_rect,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let list_clip = rect_of(
    list_rect.min.x + 1.0,
    list_rect.min.y + 1.0,
    list_rect.width() - 2.0,
    list_rect.height() - 2.0,
  )
  let lp = ui.painter().sub(list_clip)
  for i in 0..<ENV_ROWS {
    let idx = cz.env_scroll + i
    if idx >= count {
      break
    }
    let rr = rect_of(
      list_rect.min.x + 1.0,
      list_rect.min.y + 1.0 + i.to_double() * row_h,
      list_rect.width() - 2.0,
      row_h,
    )
    let resp = hit_rect(ui, rr, "env-zone-" + idx.to_string(), @hit.click)
    if resp.hovered {
      cz.hot = true
    }
    let selected = idx == cz.tz_index
    if selected {
      lp.rect(rr, fill=fade(look.accent, 0.14))
      lp.rect(rect_of(rr.min.x, rr.min.y, 2.0, rr.height()), fill=look.accent)
    } else if resp.hovered {
      lp.rect(rr, fill=fade(look.ink, 0.06))
    }
    let zone_font = mono(9.3)
    let zshown = @text.elide(
      ui.ctx().backend(),
      cz.zones[idx],
      zone_font,
      rr.width() - 20.0,
    )
    let g = galley_of(ui, zshown, zone_font)
    lp.galley(
      { x: rr.min.x + 10.0, y: rr.min.y + 5.0, },
      g,
      if selected {
        look.accent
      } else if resp.hovered {
        look.ink
      } else {
        look.ink
      },
    )
    if resp.clicked {
      cz.push("tz\t" + idx.to_string())
    }
  }
  // Thin list scrollbar.
  if count > ENV_ROWS {
    let track = rect_of(
      list_rect.max.x - 5.0,
      list_rect.min.y + 5.0,
      2.0,
      list_rect.height() - 10.0,
    )
    p.rect(track, fill=fade(look.ink, 0.08), corner=@paint.Corner::same(1.0))
    let frac = ENV_ROWS.to_double() / count.to_double()
    let th = @emath.clamp(track.height() * frac, 22.0, track.height())
    let off = if max_scroll > 0 {
      cz.env_scroll.to_double() / max_scroll.to_double() * (track.height() - th)
    } else {
      0.0
    }
    p.rect(
      rect_of(track.min.x, track.min.y + off, 2.0, th),
      fill=fade(look.ink, 0.42),
      corner=@paint.Corner::same(1.0),
    )
  }

  // Foot strip: schedule window and live clock.
  let foot_top = panel.max.y - foot_h
  p.line(
    { x: panel.min.x, y: foot_top, },
    { x: panel.max.x, y: foot_top, },
    @paint.Stroke::new(1.0, look.rule),
  )
  let foot_label = if zh {
    "定时 07:00–19:00"
  } else {
    "SCHEDULED 07:00–19:00"
  }
  draw_tracked(
    ui,
    panel.min.x + 11.0,
    foot_top + 10.0,
    foot_label,
    mono(8.8),
    look.muted,
    0.45,
  )
  |> ignore
  let clock = if cz.clock == "" { "--:--" } else { cz.clock }
  draw_text_right(
    ui,
    panel.max.x - 11.0,
    foot_top + 9.0,
    clock,
    mono(10.2),
    look.accent,
  )
}

// ---------------------------------------------------------------------------
// Footer sheet
// ---------------------------------------------------------------------------

///|
fn draw_footer_links(
  ui : @ctx.Ui,
  cz : ChromeState,
  x : Double,
  top : Double,
  col_w : Double,
  look : Look,
  heading : String,
  items : Array[(String, String, String)],
) -> Unit {
  let zh = cz.lang == "zh"
  draw_tracked(ui, x, top, heading, mono(9.0), look.muted, 1.05) |> ignore
  let font = mono(10.8)
  let mut y = top + 24.0
  for i, item in items {
    let label = if zh { item.1 } else { item.0 }
    let shown = @text.elide(ui.ctx().backend(), label, font, col_w - 4.0)
    let tw = text_width(ui, shown, font)
    let r = rect_of(x - 4.0, y - 4.0, col_w, 20.0)
    let resp = hit_rect(
      ui,
      r,
      "foot-link-" + heading + "-" + i.to_string(),
      @hit.click,
    )
    if resp.hovered {
      cz.hot = true
    }
    draw_text(
      ui,
      x,
      y,
      shown,
      font,
      if resp.hovered {
        look.accent
      } else if resp.pressed {
        look.accent
      } else {
        look.ink
      },
    )
    |> ignore
    if resp.hovered {
      ui
      .painter()
      .rect(rect_of(x, y + 14.0, tw, 1.0), fill=fade(look.accent, 0.7))
    }
    if resp.clicked {
      cz.push(item.2)
    }
    y += 22.0
  }
}

///|
pub fn draw_footer(
  ui : @ctx.Ui,
  cz : ChromeState,
  width : Double,
  height : Double,
  look : Look,
) -> Unit {
  let p = ui.painter()
  let zh = cz.lang == "zh"
  p.rect(rect_of(0.0, 0.0, width, height), fill=footer_ground(look))
  p.rect(rect_of(0.0, 0.0, width, 1.0), fill=look.rule)
  // Drafting grid marks along the sheet edge.
  let gutter = @emath.clamp(width * 0.06, 28.0, 72.0)
  let wrap_w = if width - gutter > 1180.0 { 1180.0 } else { width - gutter }
  let x0 = (width - wrap_w) / 2.0
  let para = if zh {
    "面向 MoonBit 的即时模式图形界面：一帧就是一个状态函数，输出任意宿主都能绘制的形状。"
  } else {
    "Immediate-mode graphical interfaces for MoonBit: one frame is one function of state, drawn as shapes any host can carry."
  }
  let exhibits_en : Array[(String, String, String)] = [
    ("Home · operations desk", "主页 · 操作台", "nav\tindex.html"),
    ("Guide · build a frame", "指南 · 构建一帧", "nav\tguide.html"),
    ("API · every package", "API · 全部包", "nav\tapi.html"),
    (
      "Showcase · typewriter and lab", "展示 · 打字机与实验室", "nav\tshowcase.html",
    ),
  ]
  let exhibits_zh = exhibits_en
  ignore(exhibits_zh)
  let exhibits = exhibits_en
  let repo : Array[(String, String, String)] = [
    (
      "GitHub · moonbitstack/moonegui", "GitHub · moonbitstack/moonegui", "url\thttps://github.com/moonbitstack/moonegui",
    ),
    (
      "mooncakes.io/docs/moonbitstack/moonegui", "mooncakes.io/docs/moonbitstack/moonegui",
      "url\thttps://mooncakes.io/docs/moonbitstack/moonegui",
    ),
    (
      "Apache-2.0", "Apache-2.0", "url\thttps://github.com/moonbitstack/moonegui/blob/master/LICENSE",
    ),
  ]
  let exhibits_heading = if zh { "页面" } else { "EXHIBITS" }
  let repo_heading = if zh { "仓库" } else { "REPOSITORY" }
  let stats = "MOONEGUI · V " +
    cz.version +
    " · " +
    cz.packages +
    " PKGS · " +
    cz.decls +
    " DECLS"
  let site_url = "github.com/moonbitstack/moonegui"
  let site_url_full = "https://github.com/moonbitstack/moonegui"

  if width >= 760.0 {
    let top = 36.0
    let gap = @emath.clamp(width * 0.04, 20.0, 48.0)
    let usable = wrap_w - gap * 2.0
    let c1 = usable * 0.4375
    let c2 = usable * 0.25
    let c3 = usable - c1 - c2
    let x2 = x0 + c1 + gap
    let x3 = x2 + c2 + gap
    // Brand column.
    draw_mark(ui, rect_of(x0, top, 34.0, 34.0), look)
    let bx = x0 + 34.0 + 12.0
    draw_text(ui, bx, top + 2.0, "moonbitstack/moonegui", mono(11.0), look.ink)
    |> ignore
    let pw = @emath.clamp(c1 - 46.0, 160.0, 292.0)
    let lines = wrap_text(ui, para, sans(12.6), pw)
    let mut py = top + 24.0
    for line in lines {
      draw_text(ui, bx, py, line, sans(12.6), look.muted) |> ignore
      py += 18.5
    }
    draw_footer_links(ui, cz, x2, top, c2, look, exhibits_heading, exhibits)
    draw_footer_links(ui, cz, x3, top, c3, look, repo_heading, repo)
    // Bottom instrument line.
    let bottom_y = height - 48.0
    p.line(
      { x: x0, y: bottom_y, },
      { x: x0 + wrap_w, y: bottom_y, },
      @paint.Stroke::new(1.0, look.rule),
    )
    let ty = bottom_y + 14.0
    draw_tracked(ui, x0, ty, stats, mono(9.2), look.muted, 0.7) |> ignore
    let sf = mono(9.2)
    let sw = text_width(ui, site_url, sf)
    let lr = rect_of(x0 + wrap_w - sw - 4.0, ty - 4.0, sw + 8.0, 20.0)
    let resp = hit_rect(ui, lr, "foot-web", @hit.click)
    if resp.hovered {
      cz.hot = true
    }
    draw_text(
      ui,
      x0 + wrap_w - sw,
      ty,
      site_url,
      sf,
      if resp.hovered {
        look.accent
      } else {
        look.muted
      },
    )
    |> ignore
    if resp.clicked {
      cz.push("url\t" + site_url_full)
    }
  } else {
    let mut y = 26.0
    draw_mark(ui, rect_of(x0, y, 30.0, 30.0), look)
    let bx = x0 + 42.0
    draw_text(ui, bx, y + 1.0, "moonbitstack/moonegui", mono(11.0), look.ink)
    |> ignore
    let lines = wrap_text(ui, para, sans(12.6), wrap_w - 42.0)
    let mut py = y + 21.0
    for line in lines {
      draw_text(ui, bx, py, line, sans(12.6), look.muted) |> ignore
      py += 18.5
    }
    y = if py + 8.0 > y + 30.0 { py + 8.0 } else { y + 42.0 }
    draw_footer_links(ui, cz, x0, y, wrap_w, look, exhibits_heading, exhibits)
    y += 24.0 + 22.0 * 4.0 + 16.0
    draw_footer_links(ui, cz, x0, y, wrap_w, look, repo_heading, repo)
    y += 24.0 + 22.0 * 3.0
    // Bottom anchored lines.
    let bottom_y = height - 62.0
    p.line(
      { x: x0, y: bottom_y, },
      { x: x0 + wrap_w, y: bottom_y, },
      @paint.Stroke::new(1.0, look.rule),
    )
    let ty = bottom_y + 12.0
    draw_tracked(ui, x0, ty, stats, mono(8.8), look.muted, 0.55) |> ignore
    let sf = mono(9.2)
    let sw = text_width(ui, site_url, sf)
    let lr = rect_of(x0 - 4.0, ty + 14.0, wrap_w + 8.0, 20.0)
    let resp = hit_rect(ui, lr, "foot-web", @hit.click)
    if resp.hovered {
      cz.hot = true
    }
    draw_text(
      ui,
      x0,
      ty + 18.0,
      site_url,
      sf,
      if resp.hovered {
        look.accent
      } else {
        look.ink
      },
    )
    |> ignore
    if resp.clicked {
      cz.push("url\t" + site_url_full)
    }
    ignore(sw)
  }
}

// ---------------------------------------------------------------------------
// Overlay scroll rail
// ---------------------------------------------------------------------------

///|
pub fn draw_rail(
  ui : @ctx.Ui,
  cz : ChromeState,
  width : Double,
  height : Double,
  look : Look,
  dt : Double,
  reduced : Bool,
) -> Unit {
  ignore(height)
  let view = cz.rail_view
  let total = cz.rail_total
  let visible = total > view + 2.0 && view > 1.0
  let at_top = cz.rail_scroll <= 2.0
  let target = if !visible || at_top {
    0.0
  } else if cz.rail_drag || cz.rail_hover {
    0.62
  } else {
    0.38
  }
  if reduced {
    cz.rail_alpha = target
  } else {
    let k = @emath.clamp(dt * 14.0, 0.0, 1.0)
    cz.rail_alpha = cz.rail_alpha + (target - cz.rail_alpha) * k
  }
  if !visible || cz.rail_alpha <= 0.005 {
    return
  }
  let max_scroll = total - view
  let th = @emath.clamp(view / total * view, 40.0, view)
  let travel = view - th
  let frac = if max_scroll > 0.0 {
    @emath.clamp(cz.rail_scroll / max_scroll, 0.0, 1.0)
  } else {
    0.0
  }
  let y = frac * travel
  let thumb_w = 6.0
  let x = width - 4.0 - thumb_w
  ui
  .painter()
  .rect(
    rect_of(x, y, thumb_w, th),
    fill=fade(look.ink, cz.rail_alpha),
    corner=@paint.Corner::same(3.0),
    stroke=@paint.Stroke::new(1.0, fade(look.bg, 0.55)),
  )
}
