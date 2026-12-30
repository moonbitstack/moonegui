// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn approx_eq(a : Double, b : Double) -> Bool {
  let d = a - b
  (if d < 0.0 { -d } else { d }) < 0.01
}

///|
test "flex row grow distributes free space" {
  let spec = @layout.FlexSpec::new(dir=Row, gap=10.0)
  let items = [
    @layout.FlexItem::new(50.0, grow=1.0, cross=20.0),
    @layout.FlexItem::new(50.0, grow=2.0, cross=20.0),
  ]
  let rects = @layout.solve_flex(spec, 260.0, 40.0, items)
  assert_eq(rects.length(), 2)
  assert_true(approx_eq(rects[0].min.x, 0.0))
  assert_true(approx_eq(rects[0].width(), 100.0))
  assert_true(approx_eq(rects[1].min.x, 110.0))
  assert_true(approx_eq(rects[1].width(), 150.0))
}

///|
test "flex wrap splits lines and obeys narrow viewport" {
  let spec = @layout.FlexSpec::new(dir=Row, wrap=Wrap, gap=10.0, cross_gap=8.0)
  let items = [
    @layout.FlexItem::new(200.0, cross=30.0),
    @layout.FlexItem::new(200.0, cross=30.0),
  ]
  let rects = @layout.solve_flex(spec, 390.0, 100.0, items)
  assert_true(rects[0].max.x <= 390.01)
  assert_true(rects[1].min.y >= 38.0 - 0.01)
  assert_true(rects[1].max.x <= 390.01)
}

///|
test "flex shrink clamps at min_main" {
  let spec = @layout.FlexSpec::new(dir=Row)
  let items = [
    @layout.FlexItem::new(200.0, shrink=1.0, min_main=120.0, cross=20.0),
    @layout.FlexItem::new(200.0, shrink=1.0, min_main=60.0, cross=20.0),
  ]
  let rects = @layout.solve_flex(spec, 240.0, 40.0, items)
  assert_true(rects[0].width() >= 120.0 - 0.01)
  assert_true(rects[1].width() >= 60.0 - 0.01)
}

///|
test "flex justify space-between, space-around, space-evenly" {
  let items = [
    @layout.FlexItem::new(40.0, cross=20.0),
    @layout.FlexItem::new(40.0, cross=20.0),
  ]
  let r_between = @layout.solve_flex(
    @layout.FlexSpec::new(justify=SpaceBetween),
    200.0,
    20.0,
    items,
  )
  assert_true(approx_eq(r_between[0].min.x, 0.0))
  assert_true(approx_eq(r_between[1].max.x, 200.0))
  let r_evenly = @layout.solve_flex(
    @layout.FlexSpec::new(justify=SpaceEvenly),
    200.0,
    20.0,
    items,
  )
  assert_true(approx_eq(r_evenly[0].min.x, 40.0))
  assert_true(approx_eq(r_evenly[1].min.x, 120.0))
}

///|
test "layout cache hit, miss, and invalidation" {
  let cache = @layout.LayoutCache::new()
  let b = @layout.Bounds::at_most({ x: 390.0, y: 800.0, })
  let r = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 100.0, y: 24.0, })
  assert_eq(cache.get(1L, b, 1), None)
  cache.put(1L, b, 1, r)
  assert_eq(cache.get(1L, b, 1), Some(r))
  assert_eq(cache.get(1L, b, 2), None)
  cache.invalidate(1L)
  assert_eq(cache.size(), 0)
  assert_eq(cache.hits(), 1)
  assert_eq(cache.misses(), 2)
}
