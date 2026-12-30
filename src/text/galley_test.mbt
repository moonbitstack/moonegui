// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
struct FixedMeasurer {
  cw : Double
  lh : Double
}

///|
impl @text.Measurer for FixedMeasurer with fn measure_text(self, s, _size) {
  { x: s.length().to_double() * self.cw, y: self.lh, }
}

///|
impl @text.Measurer for FixedMeasurer with fn line_height(self, _size) {
  self.lh
}

///|
test "wrap_anywhere breaks long tokens to fit max_width" {
  let m : &@text.Measurer = FixedMeasurer::{ cw: 10.0, lh: 16.0, }
  let lines = @text.wrap_anywhere("abcdefghij", 30.0, m, 14)
  assert_eq(lines, ["abc", "def", "ghi", "j"])
}

///|
test "bidi_selection_rect mirrors for RTL" {
  let ltr = @text.bidi_selection_rect(10, 1, 4, { x: 0.0, y: 0.0, }, 8.0, 16.0)
  let rtl = @text.bidi_selection_rect(
    10,
    1,
    4,
    { x: 0.0, y: 0.0, },
    8.0,
    16.0,
    is_rtl=true,
  )
  assert_eq(ltr.min.x, 8.0)
  assert_eq(ltr.width(), 24.0)
  assert_eq(rtl.min.x, 48.0)
  assert_eq(rtl.width(), 24.0)
}

///|
test "KeywordHighlighter classifies keywords comments strings and numbers" {
  let hl : &@text.Highlighter = @text.KeywordHighlighter::new(["let", "fn"])
  let spans = hl.highlight("let x = 42 // ok")
  assert_eq(spans[0].kind, Keyword)
  assert_true(spans.any(fn(s) { s.kind == NumberLit }))
  assert_true(spans.any(fn(s) { s.kind == Comment }))
}
