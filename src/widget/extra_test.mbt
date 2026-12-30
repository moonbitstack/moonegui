// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "ColorPicker preserves Oklch hue and formats hex" {
  let p = @widget.ColorPicker::new({ l: 0.6, c: 0.12, h: 240.0, a: 1.0, })
  p.set_lightness(0.8)
  assert_eq(p.oklch.h, 240.0)
  assert_true(p.contrast_against(@paint.Color::rgb(0, 0, 0)) > 1.0)
  assert_eq(@widget.color_to_hex(@paint.Color::rgb(255, 0, 16)), "#ff0010")
}

///|
test "DatePicker preserves UTC across timezone changes and handles leap years" {
  let dp = @widget.DatePicker::new({ year: 2024, month: 2, day: 1, }, 10000L)
  assert_eq(dp.month_days().length(), 29)
  dp.set_timezone({ name: "CST", offset_minutes: 480, })
  assert_eq(dp.utc_seconds, 10000L)
  assert_eq(dp.local_seconds(), 10000L + 28800L)
  dp.shift_month(12)
  assert_eq(dp.view_year, 2025)
  assert_eq(dp.month_days().length(), 28)
}

///|
test "TreeView lazily expands and collapses branches" {
  let root = @widget.TreeNode::new("r", "Root", children=[
    @widget.TreeNode::new("a", "A"),
    @widget.TreeNode::new("b", "B"),
  ])
  let tv = @widget.TreeView::new([root])
  assert_eq(tv.visible_rows().length(), 1)
  assert_true(tv.toggle("r"))
  assert_eq(tv.visible_rows().length(), 3)
  assert_false(tv.toggle("r"))
  assert_eq(tv.visible_rows().length(), 1)
}
