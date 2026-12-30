// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Perceptual Oklch color coordinates (`l in 0..1`, `c >= 0`, `h in 0..360`).
#derive(Eq, Debug)
pub(all) struct Oklch {
  l : Double
  c : Double
  h : Double
  a : Double
}

///|
/// HSV color coordinates (`h in 0..360`, `s in 0..1`, `v in 0..1`).
#derive(Eq, Debug)
pub(all) struct Hsv {
  h : Double
  s : Double
  v : Double
  a : Double
}

///|
fn srgb_to_linear(byte : Int32) -> Double {
  let s = @emath.clamp(byte.to_double() / 255.0, 0.0, 1.0)
  if s <= 0.04045 {
    s / 12.92
  } else {
    @math.pow((s + 0.055) / 1.055, 2.4)
  }
}

///|
fn linear_to_srgb(v : Double) -> Int32 {
  let c = @emath.clamp(v, 0.0, 1.0)
  let s = if c <= 0.0031308 {
    c * 12.92
  } else {
    1.055 * @math.pow(c, 1.0 / 2.4) - 0.055
  }
  let n = (s * 255.0 + 0.5).to_int()
  if n < 0 {
    0
  } else if n > 255 {
    255
  } else {
    n
  }
}

///|
/// Convert sRGB `@paint.Color` to perceptual `Oklch`.
pub fn color_to_oklch(col : @paint.Color) -> Oklch {
  let r = srgb_to_linear(col.r)
  let g = srgb_to_linear(col.g)
  let b = srgb_to_linear(col.b)
  let l = @math.pow(
    0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
    1.0 / 3.0,
  )
  let m = @math.pow(
    0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
    1.0 / 3.0,
  )
  let s = @math.pow(
    0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b,
    1.0 / 3.0,
  )
  let ll = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
  let aa = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
  let bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
  let c = @math.pow(aa * aa + bb * bb, 0.5)
  let mut h = @math.atan2(bb, aa) * 180.0 / @math.PI
  if h < 0.0 {
    h = h + 360.0
  }
  { l: ll, c, h, a: col.a.to_double() / 255.0, }
}

///|
/// Convert perceptual `Oklch` to sRGB `@paint.Color`.
pub fn oklch_to_color(ok : Oklch) -> @paint.Color {
  let rad = ok.h * @math.PI / 180.0
  let aa = ok.c * @math.cos(rad)
  let bb = ok.c * @math.sin(rad)
  let l_ = ok.l + 0.3963377774 * aa + 0.2158037573 * bb
  let m_ = ok.l - 0.1055613458 * aa - 0.0638541728 * bb
  let s_ = ok.l - 0.0894841775 * aa - 1.2914855480 * bb
  let l3 = l_ * l_ * l_
  let m3 = m_ * m_ * m_
  let s3 = s_ * s_ * s_
  let r = 4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3
  let g = -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3
  let b = -0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3
  let a = (ok.a * 255.0 + 0.5).to_int()
  @paint.Color::rgba(linear_to_srgb(r), linear_to_srgb(g), linear_to_srgb(b), a)
}

///|
fn hex_digit(n : Int32) -> String {
  let d = "0123456789abcdef"
  let i = if n < 0 { 0 } else if n > 15 { 15 } else { n }
  d[i:i + 1].to_owned()
}

///|
/// Format a `@paint.Color` as `#rrggbb` lowercase hex string.
pub fn color_to_hex(c : @paint.Color) -> String {
  "#" +
  hex_digit(c.r / 16) +
  hex_digit(c.r % 16) +
  hex_digit(c.g / 16) +
  hex_digit(c.g % 16) +
  hex_digit(c.b / 16) +
  hex_digit(c.b % 16)
}

///|
/// Stateful Oklch color picker preserving hue angle across lightness changes.
pub struct ColorPicker {
  mut oklch : Oklch
}

///|
/// Create a `ColorPicker` from an initial Oklch value.
pub fn ColorPicker::new(oklch : Oklch) -> ColorPicker {
  { oklch, }
}

///|
/// Adjust perceptual lightness `L` without drifting hue angle `h`.
pub fn ColorPicker::set_lightness(self : ColorPicker, l : Double) -> Unit {
  self.oklch = { ..self.oklch, l: @emath.clamp(l, 0.0, 1.0), }
}

///|
/// Current sRGB color output.
pub fn ColorPicker::color(self : ColorPicker) -> @paint.Color {
  oklch_to_color(self.oklch)
}

///|
/// Current WCAG 2.1 contrast ratio against `bg`.
pub fn ColorPicker::contrast_against(
  self : ColorPicker,
  bg : @paint.Color,
) -> Double {
  let fg = self.color()
  let l1 = 0.2126 * srgb_to_linear(fg.r) +
    0.7152 * srgb_to_linear(fg.g) +
    0.0722 * srgb_to_linear(fg.b)
  let l2 = 0.2126 * srgb_to_linear(bg.r) +
    0.7152 * srgb_to_linear(bg.g) +
    0.0722 * srgb_to_linear(bg.b)
  let (hi, lo) = if l1 >= l2 { (l1, l2) } else { (l2, l1) }
  (hi + 0.05) / (lo + 0.05)
}
