// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "GestureState detects click double-click drag and pinch" {
  let g = @hit.GestureState::new()
  g.pointer_down({ x: 10.0, y: 10.0, }, pressure=0.5)
  assert_eq(
    g.pointer_up({ x: 10.0, y: 10.0, }, 1.0),
    Click({ x: 10.0, y: 10.0, }),
  )
  g.pointer_down({ x: 11.0, y: 10.0, })
  assert_eq(
    g.pointer_up({ x: 11.0, y: 10.0, }, 1.2),
    DoubleClick({ x: 11.0, y: 10.0, }),
  )
  g.pointer_down({ x: 0.0, y: 0.0, })
  assert_eq(
    g.pointer_move({ x: 10.0, y: 0.0, }),
    DragStart({ x: 10.0, y: 0.0, }),
  )
  assert_eq(
    g.pointer_move({ x: 15.0, y: 0.0, }),
    DragMove({ x: 15.0, y: 0.0, }, { x: 5.0, y: 0.0, }),
  )
  assert_eq(
    g.pointer_up({ x: 15.0, y: 0.0, }, 2.0),
    DragEnd({ x: 15.0, y: 0.0, }),
  )
  let _ = g.update_touches([
    { id: 1, pos: { x: 0.0, y: 0.0, }, pressure: 1.0, },
    { id: 2, pos: { x: 10.0, y: 0.0, }, pressure: 1.0, },
  ])
  match
    g.update_touches([
      { id: 1, pos: { x: 0.0, y: 0.0, }, pressure: 1.0, },
      { id: 2, pos: { x: 20.0, y: 0.0, }, pressure: 1.0, },
    ]) {
    PinchZoom(scale~, ..) => assert_eq(scale, 2.0)
    _ => fail("expected pinch zoom")
  }
}

///|
test "occluded_by blocks clicks under higher layer and snap_dpr aligns" {
  let rects = @hit.Rects::new()
  rects.add({
    id: @id.root("modal"),
    rect: @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 100.0, y: 100.0, }),
    sense: @hit.click,
    enabled: true,
    layer: 10,
  })
  assert_true(@hit.occluded_by({ x: 50.0, y: 50.0, }, 0, rects))
  assert_false(@hit.occluded_by({ x: 50.0, y: 50.0, }, 10, rects))
  assert_eq(@hit.snap_dpr(10.26, 2.0), 10.5)
}

///|
test "place_overlay12 flips bottom-right context menu inside viewport" {
  let vp = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 400.0, y: 300.0, })
  let anchor = @emath.Rect::at({ x: 396.0, y: 296.0, }, { x: 2.0, y: 2.0, })
  let placed = @hit.place_overlay12(
    anchor,
    { x: 120.0, y: 80.0, },
    vp,
    placement=BottomStart,
  )
  assert_true(placed.min.x >= vp.min.x && placed.max.x <= vp.max.x)
  assert_true(placed.min.y >= vp.min.y && placed.max.y <= vp.max.y)
}

///|
test "GestureState::feed_raw consumes moonsurf RawInput pointer events" {
  let g = @hit.GestureState::new()
  let raw = @spec.RawInput::new(@spec.Viewport::new(320.0, 240.0), now=1.5, events=[
    @spec.Event::Pointer(
      kind=Down,
      x=20.0,
      y=30.0,
      button=Some(Primary),
      mods=@spec.Modifiers::none(),
    ),
    @spec.Event::Pointer(
      kind=Up,
      x=20.0,
      y=30.0,
      button=Some(Primary),
      mods=@spec.Modifiers::none(),
    ),
  ])
  let events = g.feed_raw(raw)
  assert_eq(events, [Click({ x: 20.0, y: 30.0, })])
}
