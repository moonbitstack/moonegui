// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "GridState virtual window handles million rows and sort/resize/reorder" {
  let grid = @widget.GridState::new(3, row_height=20.0)
  grid.set_scroll_y(10000000.0)
  let win = grid.visible_rows(1000000, 200.0)
  assert_true(win.start_row >= 0 && win.end_row <= 1000000)
  assert_true(win.end_row - win.start_row < 30)
  grid.resize_col(0, 5.0)
  assert_eq(grid.col_widths[0], 36.0)
  grid.reorder_col(0, 2)
  assert_eq(grid.col_order, [1, 2, 0])
  grid.toggle_sort(1)
  grid.toggle_sort(2, multi=true)
  assert_eq(grid.sorts.length(), 2)
  grid.begin_edit(2, 1, "hi")
  assert_eq(grid.commit_edit(), Some((2, 1, "hi")))
  let src : &@widget.GridSource = @widget.ArrayGridSource::new(["A", "B"], [
    ["1", "2"],
  ])
  assert_eq(src.cell(0, 1), "2")
}
