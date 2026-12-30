// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Four-state theme selection policy with high-contrast accessibility mode.
#derive(Eq, Debug)
pub(all) enum ThemeMode {
  System
  Light
  Dark
  Scheduled
  HighContrast
}

///|
/// Resolved concrete polarity after evaluating system preference and local hour.
#derive(Eq, Debug)
pub(all) enum ThemeKind {
  Light
  Dark
  HighContrast
}

///|
/// Resolve a `ThemeMode` into a concrete `ThemeKind`.
///
/// `Scheduled` uses dark mode when `local_hour >= 19 || local_hour < 7`.
pub fn resolve_theme(
  mode : ThemeMode,
  system_dark~ : Bool = false,
  local_hour~ : Int32 = 12,
) -> ThemeKind {
  match mode {
    Light => Light
    Dark => Dark
    HighContrast => HighContrast
    System => if system_dark { Dark } else { Light }
    Scheduled => if local_hour >= 19 || local_hour < 7 { Dark } else { Light }
  }
}

///|
/// Semantic color token palette derived for a resolved `ThemeKind`.
#derive(Eq, Debug)
pub(all) struct ThemeTokens {
  kind : ThemeKind
  text : @paint.Color
  weak_text : @paint.Color
  background : @paint.Color
  surface : @paint.Color
  hovered : @paint.Color
  active : @paint.Color
  accent : @paint.Color
  border : @paint.Color
}

///|
/// Build default WCAG-checked tokens for a concrete `ThemeKind`.
pub fn tokens_for(kind : ThemeKind) -> ThemeTokens {
  match kind {
    Light =>
      {
        kind,
        text: @paint.Color::rgb(24, 24, 30),
        weak_text: @paint.Color::rgb(88, 88, 100),
        background: @paint.Color::rgb(250, 250, 252),
        surface: @paint.Color::rgb(236, 236, 242),
        hovered: @paint.Color::rgb(224, 224, 232),
        active: @paint.Color::rgb(208, 208, 218),
        accent: @paint.Color::rgb(42, 92, 220),
        border: @paint.Color::rgb(196, 196, 206),
      }
    Dark =>
      {
        kind,
        text: @paint.Color::rgb(232, 232, 236),
        weak_text: @paint.Color::rgb(160, 160, 170),
        background: @paint.Color::rgb(22, 22, 26),
        surface: @paint.Color::rgb(38, 38, 44),
        hovered: @paint.Color::rgb(54, 54, 62),
        active: @paint.Color::rgb(72, 72, 82),
        accent: @paint.Color::rgb(112, 160, 255),
        border: @paint.Color::rgb(74, 74, 84),
      }
    HighContrast =>
      {
        kind,
        text: @paint.Color::rgb(255, 255, 255),
        weak_text: @paint.Color::rgb(228, 228, 228),
        background: @paint.Color::rgb(0, 0, 0),
        surface: @paint.Color::rgb(18, 18, 18),
        hovered: @paint.Color::rgb(40, 40, 40),
        active: @paint.Color::rgb(64, 64, 64),
        accent: @paint.Color::rgb(255, 214, 0),
        border: @paint.Color::rgb(255, 255, 255),
      }
  }
}

///|
fn linearize_channel(c : Int32) -> Double {
  let s = @emath.clamp(c.to_double() / 255.0, 0.0, 1.0)
  if s <= 0.04045 {
    s / 12.92
  } else {
    @math.pow((s + 0.055) / 1.055, 2.4)
  }
}

///|
/// Relative luminance per WCAG 2.1 in `[0.0, 1.0]`.
pub fn relative_luminance(c : @paint.Color) -> Double {
  0.2126 * linearize_channel(c.r) +
  0.7152 * linearize_channel(c.g) +
  0.0722 * linearize_channel(c.b)
}

///|
/// WCAG 2.1 contrast ratio between two opaque colors in `[1.0, 21.0]`.
pub fn contrast_ratio(fg : @paint.Color, bg : @paint.Color) -> Double {
  let l1 = relative_luminance(fg)
  let l2 = relative_luminance(bg)
  let (hi, lo) = if l1 >= l2 { (l1, l2) } else { (l2, l1) }
  (hi + 0.05) / (lo + 0.05)
}

///|
/// True when `fg` over `bg` meets WCAG AA contrast (`>= 4.5` normal, `>= 3.0` large).
pub fn meets_aa(
  fg : @paint.Color,
  bg : @paint.Color,
  large_text~ : Bool = false,
) -> Bool {
  let need = if large_text { 3.0 } else { 4.5 }
  contrast_ratio(fg, bg) >= need
}

///|
/// Convert a `@moonrgba.Color` to `@paint.Color`.
pub fn from_rgba(c : @moonrgba.Color) -> @paint.Color {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 255.0 + 0.5).to_int()
  @paint.Color::rgba(r, g, b, if a < 0 { 0 } else if a > 255 { 255 } else { a })
}

///|
/// Convert a `@paint.Color` to `@moonrgba.Color`.
pub fn to_rgba(c : @paint.Color) -> @moonrgba.Color {
  @moonrgba.Color::rgb(c.r, c.g, c.b, alpha=c.a.to_double() / 255.0)
}

///|
/// Convert perceptual Oklch `(l in 0..1, c >= 0, h in degrees)` to sRGB `@paint.Color`.
pub fn oklch_to_color(
  l : Double,
  c : Double,
  h_deg : Double,
  a~ : Int32 = 255,
) -> @paint.Color {
  let rad = h_deg * @math.PI / 180.0
  let aa = c * @math.cos(rad)
  let bb = c * @math.sin(rad)
  let l_ = l + 0.3963377774 * aa + 0.2158037573 * bb
  let m_ = l - 0.1055613458 * aa - 0.0638541728 * bb
  let s_ = l - 0.0894841775 * aa - 1.2914855480 * bb
  let l3 = l_ * l_ * l_
  let m3 = m_ * m_ * m_
  let s3 = s_ * s_ * s_
  let lr = 4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3
  let lg = -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3
  let lb = -0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3
  @paint.Color::rgba(to_srgb_byte(lr), to_srgb_byte(lg), to_srgb_byte(lb), a)
}

///|
fn to_srgb_byte(v : Double) -> Int32 {
  let clamped = @emath.clamp(v, 0.0, 1.0)
  let srgb = if clamped <= 0.0031308 {
    clamped * 12.92
  } else {
    1.055 * @math.pow(clamped, 1.0 / 2.4) - 0.055
  }
  let n = (srgb * 255.0 + 0.5).to_int()
  if n < 0 {
    0
  } else if n > 255 {
    255
  } else {
    n
  }
}

///|
/// Sparse style configuration layer used for deterministic `Preset < Config < Flat` merging.
#derive(Eq, Debug)
pub(all) struct StyleLayer {
  font_size : Double?
  spacing_x : Double?
  spacing_y : Double?
  corner : Double?
  accent : @paint.Color?
  reduced_motion : Bool?
}

///|
/// Empty overlay layer that preserves every value from lower layers.
pub fn StyleLayer::empty() -> StyleLayer {
  {
    font_size: None,
    spacing_x: None,
    spacing_y: None,
    corner: None,
    accent: None,
    reduced_motion: None,
  }
}

///|
/// Overlay `top` over `base` (right-biased, associative, idempotent).
pub fn merge_layer(base : StyleLayer, top : StyleLayer) -> StyleLayer {
  {
    font_size: match top.font_size {
      Some(_) => top.font_size
      None => base.font_size
    },
    spacing_x: match top.spacing_x {
      Some(_) => top.spacing_x
      None => base.spacing_x
    },
    spacing_y: match top.spacing_y {
      Some(_) => top.spacing_y
      None => base.spacing_y
    },
    corner: match top.corner {
      Some(_) => top.corner
      None => base.corner
    },
    accent: match top.accent {
      Some(_) => top.accent
      None => base.accent
    },
    reduced_motion: match top.reduced_motion {
      Some(_) => top.reduced_motion
      None => base.reduced_motion
    },
  }
}

///|
/// Resolve three-layer configuration with strict precedence `Preset < Config < Flat`.
pub fn merge_three(
  preset : StyleLayer,
  config : StyleLayer,
  flat : StyleLayer,
) -> StyleLayer {
  merge_layer(merge_layer(preset, config), flat)
}

///|
/// Derive perceptually uniform WCAG AA `ThemeTokens` from Oklch lightness/chroma
/// steps around `hue` degrees (defaults to `260.0` cool blue).
pub fn oklch_tokens(kind : ThemeKind, hue~ : Double = 260.0) -> ThemeTokens {
  match kind {
    Light => {
      let background = oklch_to_color(0.985, 0.004, hue)
      let text = oklch_to_color(0.2, 0.015, hue)
      let weak_text = oklch_to_color(0.45, 0.018, hue)
      let surface = oklch_to_color(0.945, 0.008, hue)
      let hovered = oklch_to_color(0.9, 0.012, hue)
      let active = oklch_to_color(0.84, 0.016, hue)
      let accent = oklch_to_color(0.5, 0.16, hue)
      let border = oklch_to_color(0.8, 0.014, hue)
      {
        kind,
        text,
        weak_text,
        background,
        surface,
        hovered,
        active,
        accent,
        border,
      }
    }
    Dark => {
      let background = oklch_to_color(0.18, 0.012, hue)
      let text = oklch_to_color(0.93, 0.006, hue)
      let weak_text = oklch_to_color(0.72, 0.012, hue)
      let surface = oklch_to_color(0.24, 0.014, hue)
      let hovered = oklch_to_color(0.3, 0.016, hue)
      let active = oklch_to_color(0.36, 0.018, hue)
      let accent = oklch_to_color(0.72, 0.14, hue)
      let border = oklch_to_color(0.4, 0.016, hue)
      {
        kind,
        text,
        weak_text,
        background,
        surface,
        hovered,
        active,
        accent,
        border,
      }
    }
    HighContrast => tokens_for(HighContrast)
  }
}
