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
