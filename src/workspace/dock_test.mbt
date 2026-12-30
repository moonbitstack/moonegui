// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "DockArea split conserves total area and round-trips JSON" {
  let area = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 800.0, y: 600.0, })
  let dock = @workspace.DockArea::new(["editor", "term"])
  dock.set_root(
    @workspace.split_node(
      dock.root,
      "root",
      "side",
      "outline",
      Right,
      ratio=0.75,
    ),
  )
  let rects = dock.layout_rects(area)
  assert_eq(rects.length(), 2)
  let mut sum = 0.0
  for pair in rects {
    sum = sum + pair.1.width() * pair.1.height()
  }
  assert_true((sum - 480000.0).abs() < 1.0e-6)
  let encoded = dock.to_json_str()
  match @workspace.DockArea::from_json_str(encoded) {
    Some(decoded) => assert_eq(decoded.root, dock.root)
    None => fail("JSON round-trip failed")
  }
}
