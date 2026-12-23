// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// One drawable element in a page layout. Coordinates are document pixels;
/// the scene shifts them by the scroll offset when it draws and hit-tests.
priv enum PgItem {
  Txt(
    x~ : Double,
    y~ : Double,
    text~ : String,
    font~ : @paint.FontId,
    color~ : @paint.Color,
    hit~ : Int32,
    hot~ : @paint.Color,
  )
  Tracked(
    x~ : Double,
    y~ : Double,
    text~ : String,
    font~ : @paint.FontId,
    color~ : @paint.Color,
    tracking~ : Double,
  )
  Box(
    rect~ : @emath.Rect,
    fill~ : @paint.Color,
    stroke~ : @paint.Color,
    sw~ : Double,
    corner~ : Double,
    hit~ : Int32,
    hot_stroke~ : @paint.Color,
  )
  Line(
    x0~ : Double,
    y0~ : Double,
    x1~ : Double,
    y1~ : Double,
    color~ : @paint.Color,
    sw~ : Double,
  )
  Dot(cx~ : Double, cy~ : Double, r~ : Double, fill~ : @paint.Color)
  Mark(x~ : Double, y~ : Double, size~ : Double)
  Slot(kind~ : PgSlot, rect~ : @emath.Rect)
}

///|
priv enum PgSlot {
  HeroLive
  HomeDesk
  DeviceBay
  TypewriterDesk
  WidgetWall
  SourceLab
  ApiSearch
}

///|
priv struct PgHit {
  rect : @emath.Rect
  salt : String
  action : String
}

///|
/// A laid-out page: draw commands, interactive regions, copy payloads and
/// named anchors, all in document coordinates.
priv struct PgLayout {
  items : Array[PgItem]
  hits : Array[PgHit]
  copies : Array[String]
  anchors : Array[(String, Double)]
  height : Double
}

///|
fn PgLayout::empty() -> PgLayout {
  { items: [], hits: [], copies: [], anchors: [], height: 0.0, }
}

///|
/// Layout builder. One instance walks the page content at a fixed width and
/// language, emitting the cached display list.
priv struct PgBuilder {
  look : Look
  zh : Bool
  w : Double
  x0 : Double
  wrap : Double
  topbar : Double
  items : Array[PgItem]
  hits : Array[PgHit]
  copies : Array[String]
  anchors : Array[(String, Double)]
  mut seq : Int32
}

///|
fn PgBuilder::new(
  w : Double,
  h : Double,
  look : Look,
  zh : Bool,
  topbar : Double,
) -> PgBuilder {
  ignore(h)
  let gutter = @emath.clamp(w * 0.06, 28.0, 72.0)
  let wrap = if w - gutter > 1180.0 { 1180.0 } else { w - gutter }
  {
    look,
    zh,
    w,
    x0: (w - wrap) / 2.0,
    wrap,
    topbar,
    items: [],
    hits: [],
    copies: [],
    anchors: [],
    seq: 0,
  }
}

///|
fn pg_new_hit(b : PgBuilder, rect : @emath.Rect, action : String) -> Int32 {
  let idx = b.hits.length()
  b.hits.push({ rect, salt: "pg-" + b.seq.to_string(), action, })
  b.seq = b.seq + 1
  idx
}

///|
fn pg_text(
  b : PgBuilder,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
) -> Unit {
  b.items.push(Txt(x~, y~, text~, font~, color~, hit=-1, hot=color))
}

///|
fn pg_text_hit(
  b : PgBuilder,
  hit : Int32,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
  hot : @paint.Color,
) -> Unit {
  b.items.push(Txt(x~, y~, text~, font~, color~, hit~, hot~))
}

///|
fn pg_tracked(
  b : PgBuilder,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
  tracking : Double,
) -> Unit {
  b.items.push(Tracked(x~, y~, text~, font~, color~, tracking~))
}

///|
fn pg_box(
  b : PgBuilder,
  rect : @emath.Rect,
  fill : @paint.Color,
  stroke : @paint.Color,
  sw : Double,
  corner : Double,
  hit : Int32,
  hot_stroke : @paint.Color,
) -> Unit {
  b.items.push(Box(rect~, fill~, stroke~, sw~, corner~, hit~, hot_stroke~))
}

///|
fn pg_line(
  b : PgBuilder,
  x0 : Double,
  y0 : Double,
  x1 : Double,
  y1 : Double,
  color : @paint.Color,
  sw : Double,
) -> Unit {
  b.items.push(Line(x0~, y0~, x1~, y1~, color~, sw~))
}

///|
fn pg_dot(
  b : PgBuilder,
  cx : Double,
  cy : Double,
  r : Double,
  fill : @paint.Color,
) -> Unit {
  b.items.push(Dot(cx~, cy~, r~, fill~))
}

///|
fn pg_mark(b : PgBuilder, x : Double, y : Double, size : Double) -> Unit {
  b.items.push(Mark(x~, y~, size~))
}

///|
fn pg_slot(b : PgBuilder, kind : PgSlot, rect : @emath.Rect) -> Unit {
  b.items.push(Slot(kind~, rect~))
}

///|
fn pg_anchor(b : PgBuilder, id : String, y : Double) -> Unit {
  b.anchors.push((id, y))
}

///|
fn pg_choose(b : PgBuilder, en : String, zh : String) -> String {
  if b.zh {
    zh
  } else {
    en
  }
}

///|
fn pg_wrap_doc(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  maxw : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
  line_h : Double,
) -> Double {
  let lines = wrap_text(ui, text, font, maxw)
  let mut cy = y
  for line in lines {
    pg_text(b, x, cy, line, font, color)
    cy += line_h
  }
  cy
}

///|
/// Character-exact wrapping for code: keeps leading indentation and never
/// drops a character, breaking only when the next glyph would overflow.
fn pg_wrap_code_line(
  ui : @ctx.Ui,
  line : String,
  font : @paint.FontId,
  maxw : Double,
) -> Array[String] {
  let out : Array[String] = []
  if line == "" {
    out.push("")
    return out
  }
  if text_width(ui, line, font) <= maxw {
    out.push(line)
    return out
  }
  let mut rest = line
  while rest != "" {
    let fit = ui.ctx().backend().measure_prefix(rest, font, maxw)
    let take = if fit < 1 { 1 } else { fit }
    if take >= rest.length() {
      out.push(rest)
      break
    }
    out.push(rest[0:take].to_owned())
    rest = rest[take:rest.length()].to_owned()
  }
  out
}

///|
fn pg_wrap_code(
  ui : @ctx.Ui,
  code : String,
  font : @paint.FontId,
  maxw : Double,
) -> Array[String] {
  let out : Array[String] = []
  for raw in code.split("\n") {
    for line in pg_wrap_code_line(ui, raw.to_owned(), font, maxw) {
      out.push(line)
    }
  }
  out
}

///|
fn pg_is_keyword(word : String) -> Bool {
  match word {
    "let"
    | "mut"
    | "fn"
    | "if"
    | "else"
    | "for"
    | "in"
    | "match"
    | "with"
    | "return"
    | "pub"
    | "priv"
    | "struct"
    | "enum"
    | "const"
    | "type"
    | "impl"
    | "trait"
    | "while"
    | "test"
    | "true"
    | "false" => true
    _ => false
  }
}

///|
fn pg_is_word_char(ch : Char) -> Bool {
  ch.is_ascii_alphabetic() || ch.is_ascii_digit() || ch == '_'
}

///|
/// Emit one syntax-coloured code line as a run of text spans positioned by
/// measured width, keeping the exact glyphs of the wrapped line.
fn pg_emit_code_line(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  line : String,
  font : @paint.FontId,
  look : Look,
) -> Unit {
  let chars = line.to_array()
  let n = chars.length()
  let mut i = 0
  let mut cx = x
  let ink = look.ink
  let kw = if b.zh && false { look.accent } else { look.accent }
  while i < n {
    let ch = chars[i]
    let mut end = i + 1
    let mut color = ink
    if ch == '/' && i + 1 < n && chars[i + 1] == '/' {
      end = n
      color = look.muted
    } else if ch == '"' {
      let mut j = i + 1
      while j < n {
        if chars[j] == '"' && chars[j - 1] != '\\' {
          j += 1
          break
        }
        j += 1
      }
      end = j
      color = look.teal
    } else if ch == '@' {
      let mut j = i + 1
      while j < n && (pg_is_word_char(chars[j]) || chars[j] == '.') {
        j += 1
      }
      end = j
      color = look.teal
    } else if ch == '\'' {
      let mut j = i + 1
      while j < n {
        if chars[j] == '\'' && chars[j - 1] != '\\' {
          j += 1
          break
        }
        j += 1
      }
      end = j
      color = look.ochre
    } else if pg_is_word_char(ch) {
      let mut j = i + 1
      while j < n && pg_is_word_char(chars[j]) {
        j += 1
      }
      end = j
      let word = line[i:j].to_owned()
      if pg_is_keyword(word) {
        color = kw
      } else if ch.is_ascii_digit() {
        color = look.ochre
      }
    } else if ch >= '0' && ch <= '9' {
      let mut j = i + 1
      while j < n &&
            (
              chars[j].is_ascii_alphabetic() ||
              chars[j].is_ascii_digit() ||
              chars[j] == '.'
            ) {
        j += 1
      }
      end = j
      color = look.ochre
    }
    let piece = line[i:end].to_owned()
    pg_text(b, cx, y, piece, font, color)
    cx += text_width(ui, piece, font)
    i = end
  }
}

///|
/// A code plate with head strip, syntax colour, optional COPY and a measured
/// height. Returns the y coordinate after the plate.
fn pg_add_code(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  maxw : Double,
  lang : String,
  filename : String,
  code : String,
  copyable : Bool,
  output : Bool,
) -> Double {
  let look = b.look
  let font = mono(if maxw < 360.0 { 10.4 } else { 11.2 })
  let line_h = 16.4
  let inner_w = maxw - 24.0
  let lines = pg_wrap_code(ui, code, font, inner_w)
  let head_h = if output { 0.0 } else { 27.0 }
  let pad = 12.0
  let h = head_h + pad * 2.0 + lines.length().to_double() * line_h
  let rect = rect_of(x, y, maxw, h)
  let fill = if output {
    if look.dark {
      @paint.Color::rgb(19, 24, 24)
    } else {
      @paint.Color::rgb(240, 235, 224)
    }
  } else {
    look.inset
  }
  let stroke = if output { fade(look.accent, 0.4) } else { look.rule }
  pg_box(b, rect, fill, stroke, 1.0, 2.0, -1, stroke)
  if !output {
    let head = rect_of(x + 1.0, y + 1.0, maxw - 2.0, head_h - 1.0)
    pg_box(
      b,
      head,
      if look.dark {
        @paint.Color::rgb(30, 37, 36)
      } else {
        @paint.Color::rgb(226, 219, 204)
      },
      @paint.clear,
      0.0,
      1.0,
      -1,
      @paint.clear,
    )
    pg_line(b, x, y + head_h, x + maxw, y + head_h, look.rule, 1.0)
    pg_text(b, x + 11.0, y + 8.5, lang, mono(8.8), look.accent)
    if filename != "" {
      pg_text(
        b,
        x + 11.0 + text_width(ui, lang, mono(8.8)) + 12.0,
        y + 8.5,
        filename,
        mono(8.8),
        look.muted,
      )
    }
    if copyable {
      let cw = 46.0
      let cr = rect_of(x + maxw - cw - 7.0, y + 5.0, cw, head_h - 9.0)
      let idx = pg_new_hit(b, cr, "copy\t" + b.copies.length().to_string())
      b.copies.push(code)
      let label = pg_choose(b, "COPY", "复制")
      pg_box(b, cr, look.panel, look.rule, 1.0, 2.0, idx, look.accent)
      let lw = tracked_width(ui, label, mono(8.0), 0.7)
      pg_text_hit(
        b,
        idx,
        cr.min.x + (cw - lw) / 2.0,
        cr.min.y + 4.5,
        label,
        mono(8.0),
        look.muted,
        look.accent,
      )
    }
  }
  let mut cy = y + head_h + pad
  for line in lines {
    pg_emit_code_line(ui, b, x + 12.0, cy, line, font, look)
    cy += line_h
  }
  y + h
}

///|
fn pg_add_output_label(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  en : String,
  zh : String,
) -> Double {
  ignore(ui)
  pg_tracked(b, x, y, pg_choose(b, en, zh), mono(8.6), b.look.muted, 1.0)
  y + 15.0
}

///|
/// A callout note with an accent edge, a bold lead label and wrapped body.
/// Returns the y after the note.
fn pg_add_note(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  maxw : Double,
  label : String,
  body : String,
) -> Double {
  let look = b.look
  let body_font = sans(12.8)
  let body_lines = wrap_text(ui, body, body_font, maxw - 28.0)
  let h = 14.0 + 17.0 + body_lines.length().to_double() * 19.0 + 8.0
  let rect = rect_of(x, y, maxw, h)
  pg_box(
    b,
    rect,
    if look.dark {
      @paint.Color::rgb(21, 27, 27)
    } else {
      @paint.Color::rgb(248, 243, 231)
    },
    look.rule,
    1.0,
    2.0,
    -1,
    @paint.clear,
  )
  pg_box(
    b,
    rect_of(x, y, 3.0, h),
    look.accent,
    @paint.clear,
    0.0,
    1.0,
    -1,
    @paint.clear,
  )
  pg_text(b, x + 14.0, y + 12.0, label, sans(13.0), look.accent)
  let mut cy = y + 32.0
  for line in body_lines {
    pg_text(b, x + 14.0, cy, line, body_font, look.muted)
    cy += 19.0
  }
  y + h
}

///|
/// Plain text link with an optional underline marker slot; returns width.
fn pg_add_link(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  action : String,
  color : @paint.Color,
) -> Double {
  let w = text_width(ui, text, font)
  let idx = pg_new_hit(b, rect_of(x - 3.0, y - 4.0, w + 6.0, 21.0), action)
  pg_text_hit(b, idx, x, y, text, font, color, b.look.accent)
  pg_box(
    b,
    rect_of(x, y + 15.0, w, 1.0),
    fade(b.look.accent, 0.0),
    fade(b.look.accent, 0.0),
    0.0,
    0.0,
    idx,
    fade(b.look.accent, 0.9),
  )
  w
}

///|
fn pg_button_width(
  ui : @ctx.Ui,
  label : String,
  font : @paint.FontId,
) -> Double {
  text_width(ui, label, font) + 30.0
}

///|
/// A keyed button block. kind: 0 normal, 1 accent, 2 ghost.
fn pg_add_button(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  label : String,
  kind : Int32,
  action : String,
  min_w : Double,
) -> Double {
  let look = b.look
  let font = mono(9.8)
  let lw = text_width(ui, label, font)
  let w = if lw + 30.0 < min_w { min_w } else { lw + 30.0 }
  let h = 32.0
  let rect = rect_of(x, y, w, h)
  let idx = pg_new_hit(b, rect, action)
  let fill = if kind == 1 { look.accent } else { look.panel }
  let stroke = if kind == 1 { look.accent } else { look.rule }
  pg_box(
    b,
    rect.translate({ x: 2.0, y: 2.0, }),
    look.shadow,
    @paint.clear,
    0.0,
    2.0,
    -1,
    @paint.clear,
  )
  pg_box(
    b,
    rect,
    fill,
    stroke,
    1.0,
    2.0,
    idx,
    if kind == 1 {
      look.accent
    } else {
      look.accent
    },
  )
  let tc = if kind == 1 { accent_ink(look) } else { look.ink }
  pg_text_hit(
    b,
    idx,
    x + (w - lw) / 2.0,
    y + 9.0,
    label,
    font,
    tc,
    if kind == 1 {
      tc
    } else {
      look.accent
    },
  )
  w
}

///|
/// Draw a row of masthead specification cells (label over value) inside one
/// bordered strip with hard shadow. Returns height.
fn pg_add_specs(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  total_w : Double,
  cells : Array[(String, String, String, Bool)],
) -> Double {
  ignore(ui)
  if cells.length() == 0 {
    return 0.0
  }
  let look = b.look
  let cols = cells.length()
  let cw = total_w / cols.to_double()
  let h = if b.w < 520.0 { 48.0 } else { 54.0 }
  let rect = rect_of(x, y, total_w, h)
  pg_box(
    b,
    rect.translate({ x: 3.0, y: 3.0, }),
    look.shadow,
    @paint.clear,
    0.0,
    2.0,
    -1,
    @paint.clear,
  )
  pg_box(b, rect, look.panel, look.rule, 1.0, 2.0, -1, @paint.clear)
  let val_font = serif(if b.w < 520.0 { 17.0 } else { 21.0 })
  for i, cell in cells {
    let cx = x + i.to_double() * cw
    if i > 0 {
      pg_line(b, cx, y + 1.0, cx, y + h - 1.0, look.rule, 1.0)
    }
    let label = if b.zh { cell.1 } else { cell.0 }
    let value = cell.2
    pg_tracked(b, cx + 10.0, y + 8.0, label, mono(8.2), look.muted, 0.7)
    pg_text(
      b,
      cx + 10.0,
      y + (if b.w < 520.0 { 20.0 } else { 23.0 }),
      value,
      val_font,
      if cell.3 {
        look.accent
      } else {
        look.ink
      },
    )
  }
  h
}

///|
/// Row of small bordered chips. Returns height (one row or two).
fn pg_add_chips(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  maxw : Double,
  labels : Array[String],
) -> Double {
  let look = b.look
  let font = mono(8.6)
  let gap = 6.0
  let mut cx = x
  let mut cy = y
  let mut used = 0.0
  let h = 22.0
  for i, label in labels {
    let w = tracked_width(ui, label, font, 0.6) + 16.0
    if used > 0.0 && used + w > maxw {
      cx = x
      cy += h + 5.0
      used = 0.0
    }
    let accent = i == 0
    let r = rect_of(cx, cy, w, h)
    pg_box(
      b,
      r,
      if accent {
        look.accent
      } else {
        look.panel
      },
      if accent {
        look.accent
      } else {
        look.rule
      },
      1.0,
      2.0,
      -1,
      @paint.clear,
    )
    pg_tracked(
      b,
      cx + 8.0,
      cy + 6.0,
      label,
      font,
      if accent {
        accent_ink(look)
      } else {
        look.muted
      },
      0.6,
    )
    used += w + gap
    cx += w + gap
  }
  cy + h - y
}

///|
/// Eyebrow: short accent rule, then tracked uppercase label.
fn pg_add_eyebrow(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  text : String,
) -> Double {
  ignore(ui)
  pg_line(b, x, y + 6.0, x + 18.0, y + 6.0, b.look.accent, 1.2)
  pg_tracked(b, x + 28.0, y, text, mono(9.6), b.look.accent, 1.3)
  14.0
}
