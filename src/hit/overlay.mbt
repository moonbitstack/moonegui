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
    Placement::Bottom =>
      if anchor.max.y + gap + h > viewport.max.y &&
        anchor.min.y - gap - h >= viewport.min.y {
        Placement::Top
      } else {
        Placement::Bottom
      }
    Placement::Top =>
      if anchor.min.y - gap - h < viewport.min.y &&
        anchor.max.y + gap + h <= viewport.max.y {
        Placement::Bottom
      } else {
        Placement::Top
      }
    Placement::Right =>
      if anchor.max.x + gap + w > viewport.max.x &&
        anchor.min.x - gap - w >= viewport.min.x {
        Placement::Left
      } else {
        Placement::Right
      }
    Placement::Left =>
      if anchor.min.x - gap - w < viewport.min.x &&
        anchor.max.x + gap + w <= viewport.max.x {
        Placement::Right
      } else {
        Placement::Left
      }
  }
  let (raw_x, raw_y) = match effective {
    Placement::Bottom => (anchor.min.x, anchor.max.y + gap)
    Placement::Top => (anchor.min.x, anchor.min.y - gap - h)
    Placement::Right => (anchor.max.x + gap, anchor.min.y)
    Placement::Left => (anchor.min.x - gap - w, anchor.min.y)
  }
  let x = clamp_axis(raw_x, w, viewport.min.x, viewport.max.x)
  let y = clamp_axis(raw_y, h, viewport.min.y, viewport.max.y)
  @emath.Rect::at({ x, y, }, { x: w, y: h, })
}

///|
/// Twelve Floating UI anchor placements covering start/center/end on all four sides.
#derive(Eq, Debug)
pub(all) enum Placement12 {
  TopStart
  Top
  TopEnd
  RightStart
  Right
  RightEnd
  BottomStart
  Bottom
  BottomEnd
  LeftStart
  Left
  LeftEnd
}

///|
/// Place a floating popup using any of the 12 Floating UI placements with
/// automatic flip on overflow and cross-axis shift inside `viewport`.
pub fn place_overlay12(
  anchor : @emath.Rect,
  popup_size : @emath.Vec2,
  viewport : @emath.Rect,
  placement~ : Placement12 = BottomStart,
  offset~ : Double = 4.0,
) -> @emath.Rect {
  let w = if popup_size.x > 0.0 { popup_size.x } else { 0.0 }
  let h = if popup_size.y > 0.0 { popup_size.y } else { 0.0 }
  let gap = if offset > 0.0 { offset } else { 0.0 }
  let side = match placement {
    TopStart | Placement12::Top | TopEnd => Placement::Top
    BottomStart | Placement12::Bottom | BottomEnd => Placement::Bottom
    LeftStart | Placement12::Left | LeftEnd => Placement::Left
    RightStart | Placement12::Right | RightEnd => Placement::Right
  }
  let base = place_overlay(
    anchor,
    { x: w, y: h, },
    viewport,
    placement=side,
    offset=gap,
  )
  let raw_x = match placement {
    TopStart | BottomStart => anchor.min.x
    Top | Bottom => anchor.centre().x - w * 0.5
    TopEnd | BottomEnd => anchor.max.x - w
    _ => base.min.x
  }
  let raw_y = match placement {
    LeftStart | RightStart => anchor.min.y
    Left | Right => anchor.centre().y - h * 0.5
    LeftEnd | RightEnd => anchor.max.y - h
    _ => base.min.y
  }
  let x = clamp_axis(raw_x, w, viewport.min.x, viewport.max.x)
  let y = clamp_axis(raw_y, h, viewport.min.y, viewport.max.y)
  @emath.Rect::at({ x, y, }, { x: w, y: h, })
}
