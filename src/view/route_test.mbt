// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "route_event runs Capture Target Bubble and supports stop" {
  let path = [@view.Tag::new(1), @view.Tag::new(2), @view.Tag::new(3)]
  let full = @view.route_event(path, fn(_, _) { false })
  assert_eq(full.length(), 5)
  assert_eq(full[0].phase, Capture)
  assert_eq(full[2].phase, Target)
  assert_eq(full[4].phase, Bubble)
  let stopped = @view.route_event(path, fn(tag, phase) {
    tag == @view.Tag::new(2) && phase == Capture
  })
  assert_eq(stopped.length(), 2)
}

///|
test "KeyMap local scope overrides global" {
  let km = @view.KeyMap::new()
  km.bind("global", "Ctrl+S", "save_file")
  km.bind("editor", "Ctrl+S", "save_buffer")
  assert_eq(km.resolve("editor", "Ctrl+S"), Some("save_buffer"))
  assert_eq(km.resolve("settings", "Ctrl+S"), Some("save_file"))
}

///|
test "build_a11y_tree maps buttons and text roles" {
  let tree = @view.build_a11y_tree(
    @view.row([@view.button("Go", @view.Tag::new(9))]),
  )
  assert_eq(tree.role, "group")
  assert_eq(tree.children[0].role, "button")
  assert_eq(tree.children[0].label, "Go")
}
