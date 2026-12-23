// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "moonegui law invariants" {
  assert_eq(@laws.clamp_scroll_offset(-5, 100), 0)
  assert_eq(@laws.clamp_scroll_offset(150, 100), 100)
  assert_eq(@laws.safe_dpi_percent(25), 50)
  assert_eq(@laws.safe_dpi_percent(500), 400)
  assert_eq(@laws.non_neg_span(20, 5), 15)
  assert_eq(@laws.non_neg_span(5, 20), 0)
  assert_eq(@laws.clamp_panel_width(10, 50, 200), 50)
}
