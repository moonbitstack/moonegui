// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "grid resolve_tracks with px, percent, fr, and minmax" {
  let w = @layout.resolve_tracks(
    [
      @layout.Track::Px(80.0),
      @layout.Track::Fr(1.0),
      @layout.Track::MinMax(min=50.0, fr=1.0),
    ],
    350.0,
    10.0,
  )
  assert_eq(w.length(), 3)
  assert_true((w[0] - 80.0).abs() < 0.01)
  assert_true((w[1] - 100.0).abs() < 0.01)
  assert_true((w[2] - 150.0).abs() < 0.01)
}

///|
test "grid solve_grid handles col_span and row_span" {
  let spec = @layout.GridSpec::new(
    [@layout.Track::Fr(1.0), @layout.Track::Fr(1.0)],
    col_gap=10.0,
    row_gap=8.0,
  )
  let items = [
    @layout.GridItem::new(0, 0, col_span=2, height=30.0),
    @layout.GridItem::new(0, 1, height=40.0),
    @layout.GridItem::new(1, 1, height=20.0),
  ]
  let rects = @layout.solve_grid(spec, 210.0, items)
  assert_true((rects[0].width() - 210.0).abs() < 0.01)
  assert_true((rects[1].min.y - 38.0).abs() < 0.01)
  assert_true((rects[1].height() - 40.0).abs() < 0.01)
  assert_true((rects[2].min.x - 110.0).abs() < 0.01)
}

///|
test "grid responsive_cols collapses at 390px" {
  assert_eq(@layout.responsive_cols(390.0, 4, 200.0), 1)
  assert_eq(@layout.responsive_cols(390.0, 4, 180.0), 2)
  assert_eq(@layout.responsive_cols(1280.0, 4, 200.0), 4)
}
