// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "OverlayStack anchors traps focus and dismisses outside" {
  let stack = @widget.OverlayStack::new()
  let vp = @emath.Rect::at({ x: 0.0, y: 0.0, }, { x: 400.0, y: 300.0, })
  let anchor = @emath.Rect::at({ x: 390.0, y: 290.0, }, { x: 8.0, y: 8.0, })
  let rect = stack.push_anchored(
    "ctx",
    ContextMenu,
    anchor,
    { x: 100.0, y: 60.0, },
    vp,
  )
  assert_true(rect.max.x <= vp.max.x && rect.max.y <= vp.max.y)
  assert_false(stack.has_focus_trap())
  let _ = stack.push_anchored(
    "dlg",
    Modal,
    @emath.Rect::at({ x: 100.0, y: 100.0, }, { x: 10.0, y: 10.0, }),
    { x: 200.0, y: 100.0, },
    vp,
  )
  assert_true(stack.has_focus_trap())
  assert_eq(@widget.trap_tab_next(2, 3), 0)
  assert_eq(@widget.trap_tab_next(0, 3, shift=true), 2)
  assert_true(stack.dismiss_outside({ x: 10.0, y: 10.0, }) >= 1)
}

///|
test "MenuState wraps and jumps by character" {
  let m = @widget.MenuState::new(["Open", "Save", "Quit"], open=true)
  assert_eq(m.prev(), 2)
  assert_eq(m.next(), 0)
  assert_eq(m.jump_char('s'), Some(1))
}
