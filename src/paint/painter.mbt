// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A rectangle large enough to contain anything, which is what "no clipping"
/// means when clipping is a rectangle.
pub let unclipped : @emath.Rect = {
  min: { x: -1.0e9, y: -1.0e9, },
  max: { x: 1.0e9, y: 1.0e9, },
}

///|
/// Where shapes are collected.
///
/// Clipping is decided here rather than by the backend: a shape completely
/// outside its clip is dropped, one completely inside loses the clip
/// altogether, and only a shape that straddles the edge carries one. A backend
/// therefore never has to intersect anything, and a canvas — whose clip can
/// only ever be made smaller — is not asked to widen one.
pub struct Painter {
  shapes : Array[Clipped]
  clip : @emath.Rect
}

///|
/// A painter that collects into its own list.
pub fn Painter::new(clip~ : @emath.Rect = unclipped) -> Painter {
  { shapes: [], clip, }
}

///|
/// A painter that draws into the same list, clipped to a smaller rectangle.
pub fn Painter::sub(self : Painter, clip : @emath.Rect) -> Painter {
  { shapes: self.shapes, clip: self.clip.intersect(clip), }
}

///|
/// Everything collected so far.
pub fn Painter::shapes(self : Painter) -> Array[Clipped] {
  self.shapes
}

///|
/// How many shapes have been collected.
pub fn Painter::count(self : Painter) -> Int32 {
  self.shapes.length()
}

///|
/// The rectangle this painter draws inside.
pub fn Painter::clip(self : Painter) -> @emath.Rect {
  self.clip
}

///|
/// Add a shape, clipping it away if it cannot be seen.
pub fn Painter::add(self : Painter, shape : Shape) -> Unit {
  let bounds = shape.bounds()
  if self.clip.intersect(bounds).is_empty() {
    return
  }
  let clip = if contains_rect(self.clip, bounds) {
    unclipped
  } else {
    self.clip
  }
  self.shapes.push({ clip, shape, })
}

///|
/// Draw a rectangle.
pub fn Painter::rect(
  self : Painter,
  rect : @emath.Rect,
  fill~ : Color = clear,
  stroke~ : Stroke = no_stroke,
  corner~ : Corner = square,
) -> Unit {
  self.add(Rect(rect~, corner~, fill~, stroke~))
}

///|
/// Draw a rounded card with an inset left accent capsule instead of a
/// single-side border on a rounded rectangle.
pub fn Painter::accent_card(
  self : Painter,
  rect : @emath.Rect,
  fill : Color,
  accent : Color,
  stroke~ : Stroke = no_stroke,
  corner~ : Corner = Corner::same(6.0),
  bar_width~ : Double = 3.0,
  bar_inset~ : Double = 4.0,
) -> Unit {
  self.rect(rect, fill~, stroke~, corner~)
  let inset = if bar_inset > 0.0 { bar_inset } else { 0.0 }
  let w = if bar_width > 0.0 { bar_width } else { 0.0 }
  let max_h = rect.height() - inset * 2.0
  if w > 0.0 && max_h > 0.0 {
    let bar = @emath.Rect::at(
      { x: rect.min.x + inset, y: rect.min.y + inset, },
      { x: w, y: max_h, },
    )
    self.rect(bar, fill=accent, corner=Corner::same(w * 0.5))
  }
}

///|
/// Draw a circle.
pub fn Painter::circle(
  self : Painter,
  centre : @emath.Vec2,
  radius : Double,
  fill~ : Color = clear,
  stroke~ : Stroke = no_stroke,
) -> Unit {
  self.add(Circle(centre~, radius~, fill~, stroke~))
}

///|
/// Draw a straight line between two points.
pub fn Painter::line(
  self : Painter,
  from : @emath.Vec2,
  to : @emath.Vec2,
  stroke : Stroke,
) -> Unit {
  self.add(Path(points=[from, to], closed=false, fill=clear, stroke~))
}

///|
/// Draw a path through several points.
pub fn Painter::path(
  self : Painter,
  points : Array[@emath.Vec2],
  closed~ : Bool = false,
  fill~ : Color = clear,
  stroke~ : Stroke = no_stroke,
) -> Unit {
  self.add(Path(points~, closed~, fill~, stroke~))
}

///|
/// Draw text that has already been laid out.
pub fn Painter::galley(
  self : Painter,
  at : @emath.Vec2,
  galley : Galley,
  color : Color,
) -> Unit {
  self.add(Text(at~, galley~, color~))
}

///|
/// Forget everything collected, which is what a new frame starts from.
pub fn Painter::clear(self : Painter) -> Unit {
  self.shapes.clear()
}

///|
/// Add shapes that were collected earlier, keeping the rectangle each one was
/// allowed to draw inside.
///
/// A tree that was not rebuilt this frame still has to be drawn, and drawing it
/// again would mean measuring and laying it out again. The shapes it produced
/// last time are still good, so they are put back in front of the same clip.
pub fn Painter::replay(self : Painter, shapes : Array[Clipped]) -> Unit {
  for item in shapes {
    if item.clip == unclipped {
      self.add(item.shape)
    } else {
      let clip = item.clip.intersect(self.clip)
      if !clip.is_empty() {
        self.shapes.push({ clip, shape: item.shape, })
      }
    }
  }
}

///|
/// The shapes collected from a mark onwards, copied out.
pub fn Painter::since(self : Painter, mark : Int32) -> Array[Clipped] {
  let out : Array[Clipped] = []
  let mut at = mark
  while at < self.shapes.length() {
    out.push(self.shapes[at])
    at = at + 1
  }
  out
}

///|
/// True when the outer rectangle holds all of the inner one.
fn contains_rect(outer : @emath.Rect, inner : @emath.Rect) -> Bool {
  inner.min.x >= outer.min.x &&
  inner.min.y >= outer.min.y &&
  inner.max.x <= outer.max.x &&
  inner.max.y <= outer.max.y
}
