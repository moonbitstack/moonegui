// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
