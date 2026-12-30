// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open text measurement seam allowing callers to plug custom font engines.
pub(open) trait Measurer {
  fn measure_text(Self, String, Int32) -> @emath.Vec2
  fn line_height(Self, Int32) -> Double
}

///|
/// Semantic token category emitted by a pluggable `Highlighter`.
#derive(Eq, Debug)
pub(all) enum SpanKind {
  Plain
  Keyword
  Ident
  StringLit
  NumberLit
  Comment
  Punct
}

///|
/// A highlighted UTF-16 code unit range `[start, end)`.
#derive(Eq, Debug)
pub(all) struct Span {
  start : Int32
  end : Int32
  kind : SpanKind
}

///|
/// Open syntax-highlighting seam for code editors and fenced Markdown blocks.
pub(open) trait Highlighter {
  fn highlight(Self, String) -> Array[Span]
}

///|
/// Default highlighter returning the entire input as a single `Plain` span.
pub struct PlainHighlighter {
  marker : Unit
}

///|
pub fn PlainHighlighter::new() -> PlainHighlighter {
  { marker: (), }
}

///|
pub impl Highlighter for PlainHighlighter with fn highlight(_self, code) {
  if code.is_empty() {
    []
  } else {
    [{ start: 0, end: code.length(), kind: Plain, }]
  }
}

///|
/// Portable text measurer backed by a parsed `moonfont.Face`.
pub struct FontMeasurer {
  face : @moonfont.Face
}

///|
pub fn FontMeasurer::new(face : @moonfont.Face) -> FontMeasurer {
  { face, }
}

///|
/// Measure a string at `size_px` using `@moonfont.Face::measure`.
pub fn FontMeasurer::measure(
  self : FontMeasurer,
  text : String,
  size_px : Int32,
) -> @emath.Vec2 {
  let m = self.face.measure(text, size_px)
  let h = m.ascent - m.descent + m.line_gap
  {
    x: m.advance.to_double(),
    y: if h > 0 {
      h.to_double()
    } else {
      size_px.to_double()
    },
  }
}

///|
/// Compute the line height at `size_px` from `face.font_metrics()`.
pub fn FontMeasurer::line_height(
  self : FontMeasurer,
  size_px : Int32,
) -> Double {
  let fm = self.face.font_metrics()
  let upm = self.face.units_per_em()
  if upm <= 0 {
    return size_px.to_double() * 1.25
  }
  let span = (fm.ascent - fm.descent + fm.line_gap).to_double()
  let h = span * size_px.to_double() / upm.to_double()
  if h > 0.0 {
    h
  } else {
    size_px.to_double() * 1.25
  }
}

///|
pub impl Measurer for FontMeasurer with fn measure_text(self, text, size_px) {
  self.measure(text, size_px)
}

///|
pub impl Measurer for FontMeasurer with fn line_height(self, size_px) {
  self.line_height(size_px)
}
