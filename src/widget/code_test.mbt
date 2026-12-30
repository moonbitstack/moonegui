// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "CodeEditor multi-cursor insert undo redo bracket match and IME rect" {
  let ed = @widget.CodeEditor::new("ab\ncd")
  ed.add_cursor(3)
  ed.insert_all("!")
  assert_eq(ed.text, "!ab\n!cd")
  assert_true(ed.undo())
  assert_eq(ed.text, "ab\ncd")
  assert_true(ed.redo())
  assert_eq(ed.text, "!ab\n!cd")
  let ed2 = @widget.CodeEditor::new("(a[b])")
  assert_eq(ed2.match_bracket(0), Some(5))
  assert_eq(ed2.match_bracket(2), Some(4))
  ed2.set_preedit(Some({ text: "ni", cursor_offset: 2, }))
  let r = ed2.ime_cursor_rect({ x: 10.0, y: 20.0, })
  assert_eq(r.min.x, 26.0)
}
