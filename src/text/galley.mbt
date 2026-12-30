// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Text shaping flags defaulting to disabled contextual ligatures.
#derive(Eq, Debug)
pub(all) struct ShapingOptions {
  contextual_ligatures : Bool
  overflow_wrap_anywhere : Bool
}

///|
/// Default UI shaping options: no contextual ligatures and anywhere-wrap enabled.
pub let default_shaping : ShapingOptions = {
  contextual_ligatures: false,
  overflow_wrap_anywhere: true,
}

///|
/// Compute the vertical top offset that optically centers ink bounds inside a box.
pub fn optical_center_y(
  rect_min_y : Double,
  rect_height : Double,
  ink_ascent : Double,
  ink_descent : Double,
) -> Double {
  let ink_h = ink_ascent + ink_descent
  rect_min_y + (rect_height - ink_h) * 0.5
}

///|
/// Break text into lines under `overflow_wrap: Anywhere` so no single long token
/// overflows `max_width`.
pub fn wrap_anywhere(
  text : String,
  max_width : Double,
  measurer : &Measurer,
  font_size : Int32,
) -> Array[String] {
  if text.is_empty() {
    return []
  }
  let limit = if max_width > 0.0 { max_width } else { 1.0 }
  let out : Array[String] = []
  let mut line = StringBuilder()
  let mut current = ""
  for ch in text {
    if ch == '\n' {
      out.push(current)
      line = StringBuilder()
      current = ""
      continue
    }
    let candidate = current + ch.to_string()
    let w = measurer.measure_text(candidate, font_size).x
    if !current.is_empty() && w > limit {
      out.push(current)
      line = StringBuilder()
      line.write_char(ch)
      current = line.to_string()
    } else {
      line.write_char(ch)
      current = line.to_string()
    }
  }
  if !current.is_empty() {
    out.push(current)
  }
  out
}

///|
/// Compute selection rectangle for a single-line span honoring LTR/RTL direction.
pub fn bidi_selection_rect(
  text_len : Int32,
  sel_start : Int32,
  sel_end : Int32,
  origin : @emath.Vec2,
  char_width : Double,
  line_h : Double,
  is_rtl~ : Bool = false,
) -> @emath.Rect {
  let n = if text_len < 0 { 0 } else { text_len }
  let a = if sel_start < 0 { 0 } else if sel_start > n { n } else { sel_start }
  let b = if sel_end < 0 { 0 } else if sel_end > n { n } else { sel_end }
  let lo = if a < b { a } else { b }
  let hi = if a > b { a } else { b }
  let x0 = if is_rtl {
    origin.x + (n - hi).to_double() * char_width
  } else {
    origin.x + lo.to_double() * char_width
  }
  let w = (hi - lo).to_double() * char_width
  @emath.Rect::at({ x: x0, y: origin.y, }, { x: w, y: line_h, })
}

///|
/// Built-in keyword highlighter implementing `Highlighter` for code blocks.
pub struct KeywordHighlighter {
  keywords : Array[String]
}

///|
/// Create a keyword highlighter with the given keyword list.
pub fn KeywordHighlighter::new(keywords : Array[String]) -> KeywordHighlighter {
  { keywords, }
}

///|
fn is_ident_char(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') ||
  (c >= 'A' && c <= 'Z') ||
  (c >= '0' && c <= '9') ||
  c == '_'
}

///|
pub impl Highlighter for KeywordHighlighter with fn highlight(self, src) {
  let spans : Array[Span] = []
  let chars = src.to_array()
  let n = chars.length()
  let mut i = 0
  while i < n {
    let ch = chars[i]
    if ch == '/' && i + 1 < n && chars[i + 1] == '/' {
      let start = i
      while i < n && chars[i] != '\n' {
        i = i + 1
      }
      spans.push({ start, end: i, kind: Comment, })
    } else if ch == '"' {
      let start = i
      i = i + 1
      while i < n && chars[i] != '"' {
        if chars[i] == '\\' && i + 1 < n {
          i = i + 2
        } else {
          i = i + 1
        }
      }
      if i < n {
        i = i + 1
      }
      spans.push({ start, end: i, kind: StringLit, })
    } else if ch >= '0' && ch <= '9' {
      let start = i
      while i < n && ((chars[i] >= '0' && chars[i] <= '9') || chars[i] == '.') {
        i = i + 1
      }
      spans.push({ start, end: i, kind: NumberLit, })
    } else if is_ident_char(ch) {
      let start = i
      let sb = StringBuilder()
      while i < n && is_ident_char(chars[i]) {
        sb.write_char(chars[i])
        i = i + 1
      }
      let word = sb.to_string()
      let is_kw = self.keywords.contains(word)
      spans.push({ start, end: i, kind: if is_kw { Keyword } else { Ident }, })
    } else {
      let start = i
      i = i + 1
      spans.push({
        start,
        end: i,
        kind: if ch == ' ' || ch == '\t' || ch == '\n' {
          Plain
        } else {
          Punct
        },
      })
    }
  }
  spans
}
