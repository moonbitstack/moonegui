// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open data source contract for virtualized `DataGrid` supporting millions of rows.
pub(open) trait GridSource {
  fn row_count(Self) -> Int32
  fn col_count(Self) -> Int32
  fn col_title(Self, Int32) -> String
  fn cell(Self, Int32, Int32) -> String
}

///|
/// Column sort direction.
#derive(Eq, Debug)
pub(all) enum SortDir {
  Asc
  Desc
}

///|
/// One column sort specification in a multi-column sort stack.
#derive(Eq, Debug)
pub(all) struct SortSpec {
  col : Int32
  dir : SortDir
}

///|
/// Virtual window `[start_row, end_row)` computed in O(1).
#derive(Eq, Debug)
pub(all) struct VisibleWindow {
  start_row : Int32
  end_row : Int32
}

///|
/// State for a virtualized columnar `DataGrid`.
pub struct GridState {
  row_height : Double
  col_widths : Array[Double]
  col_order : Array[Int32]
  mut frozen_left : Int32
  mut frozen_right : Int32
  sorts : Array[SortSpec]
  mut scroll_y : Double
  mut selected_row : Int32?
  mut selected_col : Int32?
  mut range_end : (Int32, Int32)?
  mut editing : (Int32, Int32, String)?
}

///|
/// Create a `GridState` with uniform initial column widths.
pub fn GridState::new(
  col_count : Int32,
  row_height~ : Double = 24.0,
  col_width~ : Double = 120.0,
) -> GridState {
  let widths : Array[Double] = []
  let order : Array[Int32] = []
  for i in 0..<col_count {
    widths.push(col_width)
    order.push(i)
  }
  {
    row_height: if row_height > 1.0 {
      row_height
    } else {
      24.0
    },
    col_widths: widths,
    col_order: order,
    frozen_left: 0,
    frozen_right: 0,
    sorts: [],
    scroll_y: 0.0,
    selected_row: None,
    selected_col: None,
    range_end: None,
    editing: None,
  }
}

///|
/// Compute the visible row slice `[start_row, end_row)` for `viewport_h` in O(1).
pub fn GridState::visible_rows(
  self : GridState,
  total_rows : Int32,
  viewport_h : Double,
  overscan~ : Int32 = 2,
) -> VisibleWindow {
  if total_rows <= 0 || viewport_h <= 0.0 {
    return { start_row: 0, end_row: 0, }
  }
  let raw_start = (self.scroll_y / self.row_height).to_int() - overscan
  let start_row = if raw_start < 0 {
    0
  } else if raw_start > total_rows {
    total_rows
  } else {
    raw_start
  }
  let vis = (viewport_h / self.row_height).to_int() + 1 + overscan * 2
  let raw_end = start_row + vis
  let end_row = if raw_end > total_rows { total_rows } else { raw_end }
  { start_row, end_row, }
}

///|
/// Resize column `col` with a minimum width clamp.
pub fn GridState::resize_col(
  self : GridState,
  col : Int32,
  width : Double,
  min_w~ : Double = 36.0,
) -> Unit {
  if col >= 0 && col < self.col_widths.length() {
    self.col_widths[col] = if width < min_w { min_w } else { width }
  }
}

///|
/// Reorder a column from display index `from` to `to`.
pub fn GridState::reorder_col(
  self : GridState,
  from : Int32,
  to : Int32,
) -> Unit {
  let n = self.col_order.length()
  if from < 0 || from >= n || to < 0 || to >= n || from == to {
    return
  }
  let moved = self.col_order.remove(from)
  self.col_order.insert(to, moved)
}

///|
/// Toggle multi-column sort on `col` (`Asc -> Desc -> removed`).
pub fn GridState::toggle_sort(
  self : GridState,
  col : Int32,
  multi~ : Bool = false,
) -> Unit {
  let mut existing : Int32? = None
  for i, spec in self.sorts {
    if spec.col == col {
      existing = Some(i)
      break
    }
  }
  if !multi {
    match existing {
      Some(idx) => {
        let dir = self.sorts[idx].dir
        self.sorts.clear()
        match dir {
          Asc => self.sorts.push({ col, dir: Desc, })
          Desc => ()
        }
      }
      None => {
        self.sorts.clear()
        self.sorts.push({ col, dir: Asc, })
      }
    }
  } else {
    match existing {
      Some(idx) =>
        match self.sorts[idx].dir {
          Asc => self.sorts[idx] = { col, dir: Desc, }
          Desc => {
            let _ = self.sorts.remove(idx)
          }
        }
      None => self.sorts.push({ col, dir: Asc, })
    }
  }
}

///|
/// Set vertical scroll offset (clamped non-negative).
pub fn GridState::set_scroll_y(self : GridState, y : Double) -> Unit {
  self.scroll_y = if y < 0.0 { 0.0 } else { y }
}

///|
/// Configure left and right frozen column counts.
pub fn GridState::set_frozen(
  self : GridState,
  left : Int32,
  right : Int32,
) -> Unit {
  self.frozen_left = if left < 0 { 0 } else { left }
  self.frozen_right = if right < 0 { 0 } else { right }
}

///|
/// Select a cell and optional rectangular range end.
pub fn GridState::select_cell(
  self : GridState,
  row : Int32,
  col : Int32,
  range_end? : (Int32, Int32),
) -> Unit {
  self.selected_row = Some(row)
  self.selected_col = Some(col)
  self.range_end = range_end
}

///|
/// Begin inline editing on cell `(row, col)`.
pub fn GridState::begin_edit(
  self : GridState,
  row : Int32,
  col : Int32,
  initial : String,
) -> Unit {
  self.editing = Some((row, col, initial))
}

///|
/// Commit and clear any active inline cell edit.
pub fn GridState::commit_edit(self : GridState) -> (Int32, Int32, String)? {
  let out = self.editing
  self.editing = None
  out
}

///|
/// Simple in-memory `GridSource` backed by row arrays.
pub struct ArrayGridSource {
  headers : Array[String]
  rows : Array[Array[String]]
}

///|
/// Construct an `ArrayGridSource`.
pub fn ArrayGridSource::new(
  headers : Array[String],
  rows : Array[Array[String]],
) -> ArrayGridSource {
  { headers, rows, }
}

///|
pub impl GridSource for ArrayGridSource with fn row_count(self) {
  self.rows.length()
}

///|
pub impl GridSource for ArrayGridSource with fn col_count(self) {
  self.headers.length()
}

///|
pub impl GridSource for ArrayGridSource with fn col_title(self, col) {
  if col >= 0 && col < self.headers.length() {
    self.headers[col]
  } else {
    ""
  }
}

///|
pub impl GridSource for ArrayGridSource with fn cell(self, row, col) {
  if row >= 0 && row < self.rows.length() {
    let r = self.rows[row]
    if col >= 0 && col < r.length() {
      return r[col]
    }
  }
  ""
}
