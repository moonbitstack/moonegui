// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Main-axis direction for CSS Flexbox layout.
#derive(Eq, Debug)
pub(all) enum FlexDir {
  Row
  RowReverse
  Col
  ColReverse
}

///|
/// Wrapping mode for CSS Flexbox layout.
#derive(Eq, Debug)
pub(all) enum FlexWrap {
  NoWrap
  Wrap
  WrapReverse
}

///|
/// Main-axis distribution of flex items on a line.
#derive(Eq, Debug)
pub(all) enum FlexJustify {
  Start
  Center
  End
  SpaceBetween
  SpaceAround
  SpaceEvenly
}

///|
/// Cross-axis alignment of flex items within a line.
#derive(Eq, Debug)
pub(all) enum FlexAlign {
  Start
  Center
  End
  Stretch
}

///|
/// One item participating in Flexbox solving.
#derive(Eq, Debug)
pub(all) struct FlexItem {
  basis : Double
  grow : Double
  shrink : Double
  min_main : Double
  max_main : Double
  cross : Double
}

///|
pub fn FlexItem::new(
  basis : Double,
  grow~ : Double = 0.0,
  shrink~ : Double = 1.0,
  min_main~ : Double = 0.0,
  max_main~ : Double = 1.0e9,
  cross~ : Double = 24.0,
) -> FlexItem {
  { basis, grow, shrink, min_main, max_main, cross, }
}

///|
/// Container configuration for Flexbox solving.
#derive(Eq, Debug)
pub(all) struct FlexSpec {
  dir : FlexDir
  wrap : FlexWrap
  justify : FlexJustify
  align : FlexAlign
  gap : Double
  cross_gap : Double
  padding : Double
}

///|
pub fn FlexSpec::new(
  dir~ : FlexDir = Row,
  wrap~ : FlexWrap = NoWrap,
  justify~ : FlexJustify = Start,
  align~ : FlexAlign = Start,
  gap~ : Double = 0.0,
  cross_gap~ : Double = 0.0,
  padding~ : Double = 0.0,
) -> FlexSpec {
  { dir, wrap, justify, align, gap, cross_gap, padding, }
}

///|
fn flex_clamp(v : Double, lo : Double, hi : Double) -> Double {
  if hi < lo {
    lo
  } else if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
fn flex_is_row(dir : FlexDir) -> Bool {
  match dir {
    Row | RowReverse => true
    Col | ColReverse => false
  }
}

///|
fn flex_is_rev(dir : FlexDir) -> Bool {
  match dir {
    RowReverse | ColReverse => true
    Row | Col => false
  }
}

///|
fn flex_max(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else {
    b
  }
}

///|
/// Solve CSS Flexbox item rectangles inside `(origin_x, origin_y, width, height)`.
///
/// Supports single-line and multi-line wrapping, two-pass `grow`/`shrink`
/// distribution with `min_main`/`max_main` clamping, `SpaceAround`/`SpaceEvenly`,
/// cross-axis `Stretch`, and row/column reversal.
pub fn solve_flex(
  spec : FlexSpec,
  width : Double,
  height : Double,
  items : Array[FlexItem],
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
) -> Array[@emath.Rect] {
  let n = items.length()
  let out : Array[@emath.Rect] = Array(capacity=n)
  for _ in 0..<n {
    out.push(@emath.nothing)
  }
  if n == 0 {
    return out
  }
  let pad = if spec.padding > 0.0 { spec.padding } else { 0.0 }
  let inner_w = flex_max(0.0, width - pad * 2.0)
  let inner_h = flex_max(0.0, height - pad * 2.0)
  let horizontal = flex_is_row(spec.dir)
  let reversed = flex_is_rev(spec.dir)
  let avail_main = if horizontal { inner_w } else { inner_h }
  let avail_cross = if horizontal { inner_h } else { inner_w }
  let gap = if spec.gap > 0.0 { spec.gap } else { 0.0 }
  let cgap = if spec.cross_gap > 0.0 { spec.cross_gap } else { 0.0 }
  let lines : Array[Array[Int32]] = []
  let mut cur : Array[Int32] = []
  let mut cur_used = 0.0
  for i in 0..<n {
    let base = flex_clamp(items[i].basis, items[i].min_main, items[i].max_main)
    let need = if cur.is_empty() { base } else { gap + base }
    if spec.wrap != NoWrap && !cur.is_empty() && cur_used + need > avail_main {
      lines.push(cur)
      cur = [i]
      cur_used = base
    } else {
      cur.push(i)
      cur_used = cur_used + need
    }
  }
  if !cur.is_empty() {
    lines.push(cur)
  }
  if spec.wrap == WrapReverse {
    lines.rev_in_place()
  }
  let line_cross : Array[Double] = []
  let mut total_cross = 0.0
  for li, line in lines {
    let mut tallest = 0.0
    for idx in line {
      tallest = flex_max(tallest, flex_max(0.0, items[idx].cross))
    }
    if lines.length() == 1 && avail_cross > tallest {
      tallest = avail_cross
    }
    line_cross.push(tallest)
    total_cross = total_cross + tallest
    if li + 1 < lines.length() {
      total_cross = total_cross + cgap
    }
  }
  let mut cross_pos = 0.0
  for li, line in lines {
    let lc = line.length()
    let sizes : Array[Double] = []
    let mut sum_base = 0.0
    let mut sum_grow = 0.0
    let mut sum_shrink_w = 0.0
    for idx in line {
      let it = items[idx]
      let b = flex_clamp(it.basis, it.min_main, it.max_main)
      sizes.push(b)
      sum_base = sum_base + b
      if it.grow > 0.0 {
        sum_grow = sum_grow + it.grow
      }
      if it.shrink > 0.0 {
        sum_shrink_w = sum_shrink_w + it.shrink * b
      }
    }
    let total_gap = if lc > 1 { gap * (lc - 1).to_double() } else { 0.0 }
    let free = avail_main - sum_base - total_gap
    if free > 0.0 && sum_grow > 0.0 {
      for k, idx in line {
        let it = items[idx]
        if it.grow > 0.0 {
          let next = sizes[k] + free * (it.grow / sum_grow)
          sizes[k] = flex_clamp(next, it.min_main, it.max_main)
        }
      }
    } else if free < 0.0 && sum_shrink_w > 0.0 {
      let deficit = -free
      for k, idx in line {
        let it = items[idx]
        if it.shrink > 0.0 {
          let w = it.shrink * sizes[k]
          let next = sizes[k] - deficit * (w / sum_shrink_w)
          sizes[k] = flex_clamp(next, it.min_main, it.max_main)
        }
      }
    }
    let mut used_main = total_gap
    for s in sizes {
      used_main = used_main + s
    }
    let rem = flex_max(0.0, avail_main - used_main)
    let mut lead = 0.0
    let mut extra_gap = 0.0
    match spec.justify {
      Start => ()
      Center => lead = rem * 0.5
      End => lead = rem
      SpaceBetween => if lc > 1 { extra_gap = rem / (lc - 1).to_double() }
      SpaceAround => {
        let step = rem / lc.to_double()
        lead = step * 0.5
        extra_gap = step
      }
      SpaceEvenly => {
        let step = rem / (lc + 1).to_double()
        lead = step
        extra_gap = step
      }
    }
    let lcross = line_cross[li]
    let mut pos = lead
    for step_i in 0..<lc {
      let k = if reversed { lc - 1 - step_i } else { step_i }
      let idx = line[k]
      let main_sz = sizes[k]
      let raw_c = flex_max(0.0, items[idx].cross)
      let c_sz = match spec.align {
        Stretch => lcross
        _ => raw_c
      }
      let c_off = match spec.align {
        Start | Stretch => 0.0
        Center => (lcross - c_sz) * 0.5
        End => lcross - c_sz
      }
      let rect = if horizontal {
        @emath.Rect::at(
          { x: origin_x + pad + pos, y: origin_y + pad + cross_pos + c_off, },
          { x: main_sz, y: c_sz, },
        )
      } else {
        @emath.Rect::at(
          { x: origin_x + pad + cross_pos + c_off, y: origin_y + pad + pos, },
          { x: c_sz, y: main_sz, },
        )
      }
      out[idx] = rect
      pos = pos + main_sz + gap + extra_gap
    }
    cross_pos = cross_pos + lcross + cgap
  }
  out
}
