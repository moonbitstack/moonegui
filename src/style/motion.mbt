// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Closed-form damped harmonic oscillator spring specification.
#derive(Eq, Debug)
pub(all) struct SpringSpec {
  stiffness : Double
  damping : Double
  mass : Double
}

///|
/// Critically damped spring (fastest convergence without overshoot).
pub fn SpringSpec::critical(
  stiffness~ : Double = 300.0,
  mass~ : Double = 1.0,
) -> SpringSpec {
  let k = if stiffness > 0.0 { stiffness } else { 1.0 }
  let m = if mass > 0.0 { mass } else { 1.0 }
  { stiffness: k, damping: 2.0 * @math.pow(k * m, 0.5), mass: m, }
}

///|
/// Underdamped spring with lively settle.
pub fn SpringSpec::bouncy(
  stiffness~ : Double = 300.0,
  ratio~ : Double = 0.6,
) -> SpringSpec {
  let k = if stiffness > 0.0 { stiffness } else { 1.0 }
  let r = if ratio > 0.0 && ratio < 1.0 { ratio } else { 0.6 }
  { stiffness: k, damping: 2.0 * r * @math.pow(k, 0.5), mass: 1.0, }
}

///|
/// Overdamped smooth spring with zero oscillation.
pub fn SpringSpec::gentle(stiffness~ : Double = 180.0) -> SpringSpec {
  let k = if stiffness > 0.0 { stiffness } else { 1.0 }
  { stiffness: k, damping: 2.6 * @math.pow(k, 0.5), mass: 1.0, }
}

///|
/// Evaluate closed-form spring `(position, velocity)` at elapsed time `t >= 0`
/// from initial `(from, v0)` toward `target`.
pub fn SpringSpec::sample(
  self : SpringSpec,
  t : Double,
  from : Double,
  target : Double,
  v0~ : Double = 0.0,
  reduced_motion~ : Bool = false,
) -> (Double, Double) {
  if reduced_motion || t < 0.0 {
    return if reduced_motion { (target, 0.0) } else { (from, v0) }
  }
  let m = if self.mass > 0.0 { self.mass } else { 1.0 }
  let k = if self.stiffness > 0.0 { self.stiffness } else { 1.0 }
  let c = if self.damping >= 0.0 { self.damping } else { 0.0 }
  let w0 = @math.pow(k / m, 0.5)
  let zeta = c / (2.0 * @math.pow(k * m, 0.5))
  let x0 = from - target
  let eps = 1.0e-4
  if zeta < 1.0 - eps {
    let wd = w0 * @math.pow(1.0 - zeta * zeta, 0.5)
    let e = @math.exp(-zeta * w0 * t)
    let b = (v0 + zeta * w0 * x0) / wd
    let cos_t = @math.cos(wd * t)
    let sin_t = @math.sin(wd * t)
    let x = e * (x0 * cos_t + b * sin_t)
    let v = -zeta * w0 * x + e * (-x0 * wd * sin_t + b * wd * cos_t)
    (target + x, v)
  } else if zeta > 1.0 + eps {
    let s = w0 * @math.pow(zeta * zeta - 1.0, 0.5)
    let r1 = -zeta * w0 + s
    let r2 = -zeta * w0 - s
    let c1 = (v0 - r2 * x0) / (r1 - r2)
    let c2 = x0 - c1
    let e1 = @math.exp(r1 * t)
    let e2 = @math.exp(r2 * t)
    (target + c1 * e1 + c2 * e2, c1 * r1 * e1 + c2 * r2 * e2)
  } else {
    let e = @math.exp(-w0 * t)
    let c2 = v0 + w0 * x0
    let x = e * (x0 + c2 * t)
    let v = e * (c2 - w0 * (x0 + c2 * t))
    (target + x, v)
  }
}

///|
/// CSS cubic-bezier timing curve `(x1, y1, x2, y2)`.
#derive(Eq, Debug)
pub(all) struct BezierSpec {
  x1 : Double
  y1 : Double
  x2 : Double
  y2 : Double
}

///|
/// Standard CSS ease-out curve.
pub let ease_out : BezierSpec = { x1: 0.0, y1: 0.0, x2: 0.58, y2: 1.0, }

///|
/// Standard CSS ease-in-out curve.
pub let ease_in_out : BezierSpec = { x1: 0.42, y1: 0.0, x2: 0.58, y2: 1.0, }

///|
fn cubic_coord(u : Double, p1 : Double, p2 : Double) -> Double {
  let inv = 1.0 - u
  3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u
}

///|
fn cubic_deriv(u : Double, p1 : Double, p2 : Double) -> Double {
  let inv = 1.0 - u
  3.0 * inv * inv * p1 + 6.0 * inv * u * (p2 - p1) + 3.0 * u * u * (1.0 - p2)
}

///|
/// Evaluate the bezier easing curve at normalized progress `t in [0, 1]`.
pub fn BezierSpec::evaluate(
  self : BezierSpec,
  t : Double,
  reduced_motion~ : Bool = false,
) -> Double {
  if reduced_motion || t >= 1.0 {
    return 1.0
  }
  if t <= 0.0 {
    return 0.0
  }
  let mut u = t
  for _ in 0..<8 {
    let err = cubic_coord(u, self.x1, self.x2) - t
    if err.abs() < 1.0e-6 {
      break
    }
    let d = cubic_deriv(u, self.x1, self.x2)
    if d.abs() < 1.0e-6 {
      break
    }
    u = @emath.clamp(u - err / d, 0.0, 1.0)
  }
  cubic_coord(u, self.y1, self.y2)
}

///|
/// Interpolate between two colors in perceptual Oklch space using simple gamma lerp.
pub fn lerp_color(
  from : @paint.Color,
  to : @paint.Color,
  t : Double,
  reduced_motion~ : Bool = false,
) -> @paint.Color {
  if reduced_motion {
    to
  } else {
    from.lerp(to, t)
  }
}

///|
/// Stateful animated scalar advanced frame-by-frame by `dt`.
pub struct MotionValue {
  mut value : Double
  mut velocity : Double
  mut target : Double
  spring : SpringSpec
}

///|
/// Create a settled motion value at `initial`.
pub fn MotionValue::new(
  initial : Double,
  spring~ : SpringSpec = SpringSpec::critical(),
) -> MotionValue {
  { value: initial, velocity: 0.0, target: initial, spring, }
}

///|
/// Set a new target position for this motion value.
pub fn MotionValue::set_target(self : MotionValue, target : Double) -> Unit {
  self.target = target
}

///|
/// Advance this motion value by `dt` seconds toward `target`.
pub fn MotionValue::step(
  self : MotionValue,
  dt : Double,
  reduced_motion~ : Bool = false,
) -> Double {
  if reduced_motion {
    self.value = self.target
    self.velocity = 0.0
    return self.value
  }
  let (next_v, next_vel) = self.spring.sample(
    dt,
    self.value,
    self.target,
    v0=self.velocity,
  )
  self.value = next_v
  self.velocity = next_vel
  self.value
}
