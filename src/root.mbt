// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub using @id {type Id}

///|
pub using @paint {
  type Color,
  type Corner,
  type Painter,
  type Shape,
  type Stroke,
}

///|
pub using @style {
  type MotionValue,
  type SpringSpec,
  type StyleLayer,
  type ThemeKind,
  type ThemeMode,
  type ThemeTokens,
  contrast_ratio,
  meets_aa,
  merge_layer,
  merge_three,
  oklch_to_color,
  oklch_tokens,
  resolve_theme,
  tokens_for,
}

///|
pub using @hit {
  type GestureConfig,
  type GestureEvent,
  type GestureState,
  type Placement12,
  type Response,
  type Sense,
  occluded_by,
  place_overlay12,
  snap_dpr,
}

///|
pub using @ctx {
  type Ctx,
  type Localizer,
  type Style,
  type TextRole,
  type Tone,
  type Ui,
}

///|
pub using @view {
  type A11yNode,
  type Event,
  type EventPhase,
  type Interp,
  type KeyMap,
  type Tag,
  type View,
  build_a11y_tree,
  from_html,
  from_markdown,
  route_event,
}

///|
pub using @surf {
  type EguiApp,
  type EguiEngine,
  type TargetProfile,
  step_for_target,
}
