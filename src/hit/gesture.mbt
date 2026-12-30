// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Active touch contact with optional stylus/touch pressure in `[0.0, 1.0]`.
#derive(Eq, Debug)
pub(all) struct TouchPoint {
  id : Int32
  pos : @emath.Vec2
  pressure : Double
}

///|
/// Thresholds for pointer click, double-click, and drag recognition.
#derive(Eq, Debug)
pub(all) struct GestureConfig {
  drag_threshold : Double
  double_click_time : Double
  double_click_dist : Double
}

///|
/// Default gesture thresholds tuned for desktop and touch screens.
pub let default_gesture : GestureConfig = {
  drag_threshold: 4.0,
  double_click_time: 0.35,
  double_click_dist: 6.0,
}

///|
/// Snap a logical coordinate to the nearest physical pixel on a HiDPI surface.
pub fn snap_dpr(value : Double, dpr : Double) -> Double {
  let scale = if dpr > 0.0 { dpr } else { 1.0 }
  let px = value * scale
  let rounded = if px >= 0.0 {
    (px + 0.5).to_int().to_double()
  } else {
    (px - 0.5).to_int().to_double()
  }
  rounded / scale
}

///|
/// True when `point` is occluded by a higher-layer enabled interactive widget.
pub fn occluded_by(
  point : @emath.Vec2,
  target_layer : Int32,
  rects : Rects,
) -> Bool {
  for item in rects.items {
    if item.enabled &&
      !item.sense.is_inert() &&
      item.layer > target_layer &&
      item.rect.contains(point) {
      return true
    }
  }
  false
}

///|
/// Recognized gesture output emitted for one pointer step.
#derive(Eq, Debug)
pub(all) enum GestureEvent {
  None
  Click(@emath.Vec2)
  DoubleClick(@emath.Vec2)
  DragStart(@emath.Vec2)
  DragMove(@emath.Vec2, @emath.Vec2)
  DragEnd(@emath.Vec2)
  PinchZoom(scale~ : Double, pan~ : @emath.Vec2)
}

///|
/// Stateful pointer and multi-touch gesture recognizer.
pub struct GestureState {
  config : GestureConfig
  mut down : Bool
  mut down_pos : @emath.Vec2
  mut last_pos : @emath.Vec2
  mut dragging : Bool
  mut last_click_time : Double
  mut last_click_pos : @emath.Vec2
  mut last_pressure : Double
  mut prev_pinch_dist : Double?
  mut prev_pinch_center : @emath.Vec2?
}

///|
/// Create an idle gesture recognizer.
pub fn GestureState::new(
  config~ : GestureConfig = default_gesture,
) -> GestureState {
  {
    config,
    down: false,
    down_pos: @emath.zero,
    last_pos: @emath.zero,
    dragging: false,
    last_click_time: -10.0,
    last_click_pos: @emath.zero,
    last_pressure: 0.0,
    prev_pinch_dist: None,
    prev_pinch_center: None,
  }
}

///|
/// Handle primary pointer press.
pub fn GestureState::pointer_down(
  self : GestureState,
  pos : @emath.Vec2,
  pressure~ : Double = 1.0,
) -> Unit {
  self.down = true
  self.dragging = false
  self.down_pos = pos
  self.last_pos = pos
  self.last_pressure = @emath.clamp(pressure, 0.0, 1.0)
}

///|
/// Handle primary pointer move; returns drag event once threshold is exceeded.
pub fn GestureState::pointer_move(
  self : GestureState,
  pos : @emath.Vec2,
  pressure~ : Double = 1.0,
) -> GestureEvent {
  self.last_pressure = @emath.clamp(pressure, 0.0, 1.0)
  if !self.down {
    self.last_pos = pos
    return None
  }
  let delta = pos - self.last_pos
  self.last_pos = pos
  if !self.dragging {
    if (pos - self.down_pos).length() >= self.config.drag_threshold {
      self.dragging = true
      return DragStart(pos)
    }
    return None
  }
  DragMove(pos, delta)
}

///|
/// Handle primary pointer release; returns click, double-click, or drag-end.
pub fn GestureState::pointer_up(
  self : GestureState,
  pos : @emath.Vec2,
  now : Double,
) -> GestureEvent {
  if !self.down {
    return None
  }
  self.down = false
  self.last_pos = pos
  if self.dragging {
    self.dragging = false
    return DragEnd(pos)
  }
  let dt = now - self.last_click_time
  let dist = (pos - self.last_click_pos).length()
  if dt >= 0.0 &&
    dt <= self.config.double_click_time &&
    dist <= self.config.double_click_dist {
    self.last_click_time = -10.0
    DoubleClick(pos)
  } else {
    self.last_click_time = now
    self.last_click_pos = pos
    Click(pos)
  }
}

///|
/// Update two-finger pinch/pan gesture from current touch contacts.
pub fn GestureState::update_touches(
  self : GestureState,
  touches : Array[TouchPoint],
) -> GestureEvent {
  if touches.length() < 2 {
    self.prev_pinch_dist = None
    self.prev_pinch_center = None
    return None
  }
  let a = touches[0].pos
  let b = touches[1].pos
  let dist = (b - a).length()
  let center : @emath.Vec2 = { x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5, }
  let out = match (self.prev_pinch_dist, self.prev_pinch_center) {
    (Some(pd), Some(pc)) =>
      if pd > 1.0e-3 {
        PinchZoom(scale=dist / pd, pan=center - pc)
      } else {
        None
      }
    _ => None
  }
  self.prev_pinch_dist = Some(dist)
  self.prev_pinch_center = Some(center)
  out
}

///|
/// Feed a single `@moonsurf/spec.Event` directly into the gesture state machine.
pub fn GestureState::feed_event(
  self : GestureState,
  ev : @spec.Event,
  time : Double,
) -> GestureEvent {
  match ev {
    @spec.Event::Pointer(kind~, x~, y~, ..) => {
      let pos : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Down => {
          self.pointer_down(pos)
          None
        }
        @spec.PointerKind::Move => self.pointer_move(pos)
        @spec.PointerKind::Up => self.pointer_up(pos, time)
        @spec.PointerKind::Cancel => {
          self.down = false
          self.dragging = false
          None
        }
      }
    }
    @spec.Event::PointerInput(kind~, x~, y~, pressure~, ..) => {
      let pos : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Down => {
          self.pointer_down(pos, pressure~)
          None
        }
        @spec.PointerKind::Move => self.pointer_move(pos, pressure~)
        @spec.PointerKind::Up => self.pointer_up(pos, time)
        @spec.PointerKind::Cancel => {
          self.down = false
          self.dragging = false
          None
        }
      }
    }
    @spec.Event::Touch(kind~, x~, y~, pressure~, ..) => {
      let pos : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Down => {
          self.pointer_down(pos, pressure~)
          None
        }
        @spec.PointerKind::Move => self.pointer_move(pos, pressure~)
        @spec.PointerKind::Up => self.pointer_up(pos, time)
        @spec.PointerKind::Cancel => {
          self.down = false
          self.dragging = false
          None
        }
      }
    }
    @spec.Event::Gesture(kind~, ..) =>
      match kind {
        @spec.GestureKind::Pinch(scale~) => PinchZoom(scale~, pan=@emath.zero)
        @spec.GestureKind::Pan(dx~, dy~) =>
          PinchZoom(scale=1.0, pan={ x: dx, y: dy, })
        @spec.GestureKind::Rotate(..) => None
      }
    _ => None
  }
}

///|
/// Process all pointer/touch/gesture events from a `@moonsurf/spec.RawInput`.
pub fn GestureState::feed_raw(
  self : GestureState,
  raw : @spec.RawInput,
) -> Array[GestureEvent] {
  let out : Array[GestureEvent] = []
  for ev in raw.events {
    let g = self.feed_event(ev, raw.now)
    if g != None {
      out.push(g)
    }
  }
  out
}
