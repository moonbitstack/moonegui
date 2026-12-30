// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "NodeCamera zoom_at anchors world coordinate within 1e-6" {
  let cam = @workspace.NodeCamera::new()
  let anchor : @emath.Vec2 = { x: 320.0, y: 240.0, }
  let before = cam.screen_to_world(anchor)
  cam.zoom_at(anchor, 2.5)
  let after = cam.screen_to_world(anchor)
  assert_true((after.x - before.x).abs() < 1.0e-6)
  assert_true((after.y - before.y).abs() < 1.0e-6)
  cam.zoom_at(anchor, 100.0)
  assert_eq(cam.zoom, 8.0)
  cam.zoom_at(anchor, 0.001)
  assert_eq(cam.zoom, 0.1)
}

///|
test "NodeEditor rejects cycles and box-selects nodes" {
  let ed = @workspace.NodeEditor::new()
  ed.nodes.push({
    id: "a",
    title: "A",
    rect: @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 100.0, y: 60.0, }),
    pins: [],
    selected: false,
  })
  ed.nodes.push({
    id: "b",
    title: "B",
    rect: @emath.Rect::at({ x: 200.0, y: 0.0, }, { x: 100.0, y: 60.0, }),
    pins: [],
    selected: false,
  })
  assert_true(ed.connect("a", "out", "b", "in"))
  assert_false(ed.connect("b", "out", "a", "in"))
  assert_false(ed.connect("a", "out", "a", "in"))
  assert_eq(
    ed.box_select(
      @emath.Rect::at({ x: -10.0, y: -10.0, }, { x: 150.0, y: 100.0, }),
    ),
    1,
  )
}
