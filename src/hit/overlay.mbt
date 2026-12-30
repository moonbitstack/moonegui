// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Preferred side for positioning a floating overlay relative to its anchor.
#derive(Eq, Debug)
pub(all) enum Placement {
  Top
  Bottom
  Left
  Right
}

///|
fn clamp_axis(pos : Double, size : Double, lo : Double, hi : Double) -> Double {
  let max_pos = hi - size
  if max_pos <= lo {
    lo
  } else if pos < lo {
    lo
  } else if pos > max_pos {
    max_pos
  } else {
    pos
  }
}

///|
/// Place a floating popup (`popup_size`) next to `anchor` within `viewport`.
///
/// Automatically flips to the opposite side when the preferred side would clip
/// past the viewport boundary, and shifts along the cross axis so the overlay
/// stays completely visible when `popup_size <= viewport.size()`.
pub fn place_overlay(
  anchor : @emath.Rect,
  popup_size : @emath.Vec2,
  viewport : @emath.Rect,
  placement~ : Placement = Bottom,
  offset~ : Double = 4.0,
) -> @emath.Rect {
  let w = if popup_size.x > 0.0 { popup_size.x } else { 0.0 }
  let h = if popup_size.y > 0.0 { popup_size.y } else { 0.0 }
  let gap = if offset > 0.0 { offset } else { 0.0 }
  let effective = match placement {
    Bottom =>
      if anchor.max.y + gap + h > viewport.max.y &&
        anchor.min.y - gap - h >= viewport.min.y {
        Top
      } else {
        Bottom
      }
    Top =>
      if anchor.min.y - gap - h < viewport.min.y &&
        anchor.max.y + gap + h <= viewport.max.y {
        Bottom
      } else {
        Top
      }
    Right =>
      if anchor.max.x + gap + w > viewport.max.x &&
        anchor.min.x - gap - w >= viewport.min.x {
        Left
      } else {
        Right
      }
    Left =>
      if anchor.min.x - gap - w < viewport.min.x &&
        anchor.max.x + gap + w <= viewport.max.x {
        Right
      } else {
        Left
      }
  }
  let (raw_x, raw_y) = match effective {
    Bottom => (anchor.min.x, anchor.max.y + gap)
    Top => (anchor.min.x, anchor.min.y - gap - h)
    Right => (anchor.max.x + gap, anchor.min.y)
    Left => (anchor.min.x - gap - w, anchor.min.y)
  }
  let x = clamp_axis(raw_x, w, viewport.min.x, viewport.max.x)
  let y = clamp_axis(raw_y, h, viewport.min.y, viewport.max.y)
  @emath.Rect::at({ x, y, }, { x: w, y: h, })
}
