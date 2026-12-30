// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "resolve_theme handles all four states and scheduled hours" {
  assert_eq(@style.resolve_theme(Light, system_dark=true), Light)
  assert_eq(@style.resolve_theme(Dark, system_dark=false), Dark)
  assert_eq(@style.resolve_theme(HighContrast), HighContrast)
  assert_eq(@style.resolve_theme(System, system_dark=true), Dark)
  assert_eq(@style.resolve_theme(System, system_dark=false), Light)
  assert_eq(@style.resolve_theme(Scheduled, local_hour=12), Light)
  assert_eq(@style.resolve_theme(Scheduled, local_hour=20), Dark)
  assert_eq(@style.resolve_theme(Scheduled, local_hour=6), Dark)
}

///|
test "theme tokens meet WCAG AA contrast" {
  for kind in [@style.ThemeKind::Light, Dark, HighContrast] {
    let tok = @style.tokens_for(kind)
    assert_true(@style.meets_aa(tok.text, tok.background))
    let otok = @style.oklch_tokens(kind, hue=240.0)
    assert_true(@style.meets_aa(otok.text, otok.background))
    assert_true(@style.meets_aa(otok.weak_text, otok.background))
  }
}

///|
test "three layer merge honors Preset < Config < Flat and is idempotent" {
  let preset = {
    ..@style.StyleLayer::empty(),
    font_size: Some(12.0),
    corner: Some(2.0),
  }
  let config = { ..@style.StyleLayer::empty(), font_size: Some(14.0), }
  let flat = { ..@style.StyleLayer::empty(), corner: Some(6.0), }
  let merged = @style.merge_three(preset, config, flat)
  assert_eq(merged.font_size, Some(14.0))
  assert_eq(merged.corner, Some(6.0))
  assert_eq(@style.merge_layer(merged, merged), merged)
}

///|
test "critical spring converges without overshoot and respects reduced_motion" {
  let sp = @style.SpringSpec::critical(stiffness=300.0)
  for step in 0..<=20 {
    let t = step.to_double() * 0.05
    let (p, _) = sp.sample(t, 0.0, 100.0)
    assert_true(p <= 100.01)
  }
  let (snapped, vel) = sp.sample(0.0, 0.0, 100.0, reduced_motion=true)
  assert_eq(snapped, 100.0)
  assert_eq(vel, 0.0)
  assert_eq(@style.ease_out.evaluate(0.0), 0.0)
  assert_eq(@style.ease_out.evaluate(1.0), 1.0)
  assert_eq(@style.ease_out.evaluate(0.1, reduced_motion=true), 1.0)
}
