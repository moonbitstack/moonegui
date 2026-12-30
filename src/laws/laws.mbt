// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub fn clamp_scroll_offset(
  offset : Int32,
  max_scroll : Int32,
) -> Int32 where {
  proof_require: max_scroll >= 0,
  proof_ensure: result => result >= 0 && result <= max_scroll,
} {
  if offset < 0 {
    0
  } else if offset > max_scroll {
    max_scroll
  } else {
    offset
  }
}

///|
pub fn safe_dpi_percent(
  scale_pct : Int32,
) -> Int32 where {
  proof_ensure: result => result >= 50 && result <= 400,
} {
  if scale_pct < 50 {
    50
  } else if scale_pct > 400 {
    400
  } else {
    scale_pct
  }
}

///|
pub fn non_neg_span(
  end_pos : Int32,
  start_pos : Int32,
) -> Int32 where {
  proof_ensure: result => result >= 0,
} {
  if end_pos > start_pos {
    end_pos - start_pos
  } else {
    0
  }
}

///|
pub fn clamp_panel_width(
  width : Int32,
  min_w : Int32,
  max_w : Int32,
) -> Int32 where {
  proof_require: min_w >= 0 && max_w >= min_w,
  proof_ensure: result => result >= min_w && result <= max_w,
} {
  if width < min_w {
    min_w
  } else if width > max_w {
    max_w
  } else {
    width
  }
}

///|
pub fn clamp_split_ratio_bp(
  ratio_bp : Int32,
) -> Int32 where {
  proof_ensure: result => result >= 0 && result <= 10000,
} {
  if ratio_bp < 0 {
    0
  } else if ratio_bp > 10000 {
    10000
  } else {
    ratio_bp
  }
}

///|
pub fn flex_free_space_non_neg(
  available : Int32,
  used : Int32,
  gaps : Int32,
) -> Int32 where {
  proof_require: available >= 0 && used >= 0 && gaps >= 0,
  proof_ensure: result => result >= 0 && result <= available,
} {
  let rem = available - used - gaps
  if rem > 0 {
    rem
  } else {
    0
  }
}

///|
pub fn flex_item_bounded(
  raw : Int32,
  min_w : Int32,
  max_w : Int32,
) -> Int32 where {
  proof_require: min_w >= 0 && max_w >= min_w,
  proof_ensure: result => result >= min_w && result <= max_w,
} {
  if raw < min_w {
    min_w
  } else if raw > max_w {
    max_w
  } else {
    raw
  }
}

///|
pub fn grid_track_non_neg(
  remaining : Int32,
  share : Int32,
) -> Int32 where {
  proof_require: remaining >= 0 && share >= 0,
  proof_ensure: result => result >= 0 && result <= remaining,
} {
  if share > remaining {
    remaining
  } else {
    share
  }
}

///|
pub fn narrow_viewport_right_bound(
  child_x : Int32,
  child_w : Int32,
  vp_w : Int32,
) -> Int32 where {
  proof_require: child_x >= 0 && child_w >= 0 && vp_w >= 0 && child_x <= vp_w,
  proof_ensure: result => result >= 0 && child_x + result <= vp_w,
} {
  let room = vp_w - child_x
  if child_w > room {
    room
  } else {
    child_w
  }
}

///|
pub fn virtual_window_valid(
  start : Int32,
  count : Int32,
  total : Int32,
) -> Int32 where {
  proof_require: total >= 0 && count >= 0,
  proof_ensure: result => result >= 0 && result <= total,
} {
  let s = if start < 0 { 0 } else if start > total { total } else { start }
  let e = s + count
  if e > total {
    total
  } else {
    e
  }
}

///|
pub fn overlay_shift_in_bounds(
  raw_pos : Int32,
  size : Int32,
  vp_size : Int32,
) -> Int32 where {
  proof_require: size >= 0 && vp_size >= size,
  proof_ensure: result => result >= 0 && result + size <= vp_size,
} {
  let max_pos = vp_size - size
  if raw_pos < 0 {
    0
  } else if raw_pos > max_pos {
    max_pos
  } else {
    raw_pos
  }
}

///|
pub fn overlay_flip_in_bounds(
  anchor_min : Int32,
  anchor_max : Int32,
  size : Int32,
  vp_size : Int32,
) -> Int32 where {
  proof_require: anchor_min >= 0 &&
  anchor_max >= anchor_min &&
  size >= 0 &&
  vp_size >= size,
  proof_ensure: result => result >= 0 && result + size <= vp_size,
} {
  let below = anchor_max
  let above = anchor_min - size
  let chosen = if below + size <= vp_size {
    below
  } else if above >= 0 {
    above
  } else {
    vp_size - size
  }
  let max_pos = vp_size - size
  if chosen < 0 {
    0
  } else if chosen > max_pos {
    max_pos
  } else {
    chosen
  }
}

///|
pub fn dock_split_sum(
  total : Int32,
  left : Int32,
) -> Int32 where {
  proof_require: total >= 0,
  proof_ensure: result => result >= 0 && result <= total,
} {
  let safe_left = if left < 0 { 0 } else if left > total { total } else { left }
  total - safe_left
}

///|
pub fn responsive_col_count(
  fit : Int32,
  max_cols : Int32,
) -> Int32 where {
  proof_require: max_cols >= 1,
  proof_ensure: result => result >= 1 && result <= max_cols,
} {
  if fit < 1 {
    1
  } else if fit > max_cols {
    max_cols
  } else {
    fit
  }
}
