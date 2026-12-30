// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "overlay flips upward near bottom-right corner" {
  let vp = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 400.0, y: 300.0, })
  let anchor = @emath.Rect::at({ x: 360.0, y: 270.0, }, { x: 36.0, y: 26.0, })
  let popup = @hit.place_overlay(
    anchor,
    { x: 140.0, y: 100.0, },
    vp,
    placement=Bottom,
  )
  assert_true(popup.max.x <= vp.max.x + 0.01)
  assert_true(popup.max.y <= vp.max.y + 0.01)
  assert_true(popup.min.x >= vp.min.x - 0.01)
  assert_true(popup.min.y >= vp.min.y - 0.01)
  assert_true(popup.max.y <= anchor.min.y)
}

///|
test "overlay shifts horizontally inside narrow viewport" {
  let vp = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 390.0, y: 600.0, })
  let anchor = @emath.Rect::at({ x: 320.0, y: 40.0, }, { x: 60.0, y: 24.0, })
  let popup = @hit.place_overlay(
    anchor,
    { x: 180.0, y: 80.0, },
    vp,
    placement=Bottom,
  )
  assert_true(popup.min.y >= anchor.max.y)
  assert_true(popup.max.x <= 390.01)
  assert_true(popup.min.x >= 0.0)
}
