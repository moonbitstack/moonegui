// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Track sizing definition for CSS Grid layout.
#derive(Eq, Debug)
pub(all) enum Track {
  Px(Double)
  Percent(Double)
  Fr(Double)
  MinMax(min~ : Double, fr~ : Double)
}

///|
/// One item placed inside a CSS Grid container.
#derive(Eq, Debug)
pub(all) struct GridItem {
  col : Int32
  row : Int32
  col_span : Int32
  row_span : Int32
  height : Double
}

///|
pub fn GridItem::new(
  col : Int32,
  row : Int32,
  col_span~ : Int32 = 1,
  row_span~ : Int32 = 1,
  height~ : Double = 28.0,
) -> GridItem {
  {
    col: if col < 0 {
      0
    } else {
      col
    },
    row: if row < 0 {
      0
    } else {
      row
    },
    col_span: if col_span < 1 {
      1
    } else {
      col_span
    },
    row_span: if row_span < 1 {
      1
    } else {
      row_span
    },
    height: if height < 0.0 {
      0.0
    } else {
      height
    },
  }
}

///|
/// Container configuration for CSS Grid solving.
#derive(Eq, Debug)
pub(all) struct GridSpec {
  cols : Array[Track]
  col_gap : Double
  row_gap : Double
  padding : Double
}

///|
pub fn GridSpec::new(
  cols : Array[Track],
  col_gap~ : Double = 0.0,
  row_gap~ : Double = 0.0,
  padding~ : Double = 0.0,
) -> GridSpec {
  { cols, col_gap, row_gap, padding, }
}

///|
/// Collapse column count gracefully on narrow viewports (e.g. `390px` phones).
pub fn responsive_cols(
  width : Double,
  max_cols : Int32,
  min_col_w : Double,
) -> Int32 {
  let limit = if max_cols < 1 { 1 } else { max_cols }
  if min_col_w <= 0.0 || width <= 0.0 {
    return 1
  }
  let fit = (width / min_col_w).to_int()
  if fit < 1 {
    1
  } else if fit > limit {
    limit
  } else {
    fit
  }
}

///|
/// Resolve CSS Grid track definitions against `available` width and `gap`.
/// Guarantees every returned track width is non-negative.
pub fn resolve_tracks(
  tracks : Array[Track],
  available : Double,
  gap : Double,
) -> Array[Double] {
  let n = tracks.length()
  if n == 0 {
    return []
  }
  let safe_gap = if gap > 0.0 { gap } else { 0.0 }
  let total_gap = if n > 1 { safe_gap * (n - 1).to_double() } else { 0.0 }
  let room = if available > total_gap { available - total_gap } else { 0.0 }
  let out : Array[Double] = Array(capacity=n)
  let mut fixed_sum = 0.0
  let mut fr_sum = 0.0
  for t in tracks {
    match t {
      Px(v) => {
        let w = if v > 0.0 { v } else { 0.0 }
        out.push(w)
        fixed_sum = fixed_sum + w
      }
      Percent(p) => {
        let w = if p > 0.0 { room * p / 100.0 } else { 0.0 }
        out.push(w)
        fixed_sum = fixed_sum + w
      }
      Fr(f) => {
        let wf = if f > 0.0 { f } else { 0.0 }
        out.push(0.0)
        fr_sum = fr_sum + wf
      }
      MinMax(min~, fr~) => {
        let wm = if min > 0.0 { min } else { 0.0 }
        let wf = if fr > 0.0 { fr } else { 0.0 }
        out.push(wm)
        fixed_sum = fixed_sum + wm
        fr_sum = fr_sum + wf
      }
    }
  }
  let rem = if room > fixed_sum { room - fixed_sum } else { 0.0 }
  if fr_sum > 0.0 && rem > 0.0 {
    let unit = rem / fr_sum
    for i, t in tracks {
      match t {
        Fr(f) => if f > 0.0 { out[i] = f * unit }
        MinMax(min~, fr~) => {
          let base = if min > 0.0 { min } else { 0.0 }
          if fr > 0.0 {
            out[i] = base + fr * unit
          }
        }
        _ => ()
      }
    }
  }
  out
}

///|
/// Solve explicit CSS Grid item rectangles inside `width`.
pub fn solve_grid(
  spec : GridSpec,
  width : Double,
  items : Array[GridItem],
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
) -> Array[@emath.Rect] {
  let n = items.length()
  if n == 0 {
    return []
  }
  let pad = if spec.padding > 0.0 { spec.padding } else { 0.0 }
  let cgap = if spec.col_gap > 0.0 { spec.col_gap } else { 0.0 }
  let rgap = if spec.row_gap > 0.0 { spec.row_gap } else { 0.0 }
  let inner_w = if width > pad * 2.0 { width - pad * 2.0 } else { 0.0 }
  let tracks = if spec.cols.is_empty() { [Track::Fr(1.0)] } else { spec.cols }
  let col_w = resolve_tracks(tracks, inner_w, cgap)
  let col_n = col_w.length()
  let col_x : Array[Double] = []
  let mut cx = 0.0
  for w in col_w {
    col_x.push(cx)
    cx = cx + w + cgap
  }
  let mut max_row = 0
  for it in items {
    let end_r = it.row + it.row_span
    if end_r > max_row {
      max_row = end_r
    }
  }
  let row_h : Array[Double] = Array(capacity=max_row)
  for _ in 0..<max_row {
    row_h.push(0.0)
  }
  for it in items {
    if it.row_span == 1 && it.height > row_h[it.row] {
      row_h[it.row] = it.height
    }
  }
  for it in items {
    if it.row_span > 1 {
      let mut span_h = rgap * (it.row_span - 1).to_double()
      for r in it.row..<(it.row + it.row_span) {
        span_h = span_h + row_h[r]
      }
      if it.height > span_h {
        let extra = (it.height - span_h) / it.row_span.to_double()
        for r in it.row..<(it.row + it.row_span) {
          row_h[r] = row_h[r] + extra
        }
      }
    }
  }
  let row_y : Array[Double] = []
  let mut ry = 0.0
  for h in row_h {
    row_y.push(ry)
    ry = ry + h + rgap
  }
  let out : Array[@emath.Rect] = Array(capacity=n)
  for it in items {
    let c0 = if it.col >= col_n { col_n - 1 } else { it.col }
    let c1_raw = c0 + it.col_span
    let c1 = if c1_raw > col_n { col_n } else { c1_raw }
    let mut w = if c1 > c0 + 1 { cgap * (c1 - c0 - 1).to_double() } else { 0.0 }
    for c in c0..<c1 {
      w = w + col_w[c]
    }
    let mut h = if it.row_span > 1 {
      rgap * (it.row_span - 1).to_double()
    } else {
      0.0
    }
    for r in it.row..<(it.row + it.row_span) {
      h = h + row_h[r]
    }
    out.push(
      @emath.Rect::at(
        { x: origin_x + pad + col_x[c0], y: origin_y + pad + row_y[it.row], },
        { x: w, y: h, },
      ),
    )
  }
  out
}
