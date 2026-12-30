// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "CommandPalette ranks fuzzy matches with MRU boost" {
  let pal = @widget.CommandPalette::new([
    { id: "open", label: "File: Open", shortcut: Some("Ctrl+O"), mru_rank: 0, },
    { id: "save", label: "File: Save", shortcut: Some("Ctrl+S"), mru_rank: 5, },
  ])
  let hits = pal.filter("fs")
  assert_eq(hits.length(), 1)
  assert_eq(hits[0].item.id, "save")
  assert_eq(pal.select_next(2), 1)
  assert_eq(pal.select_prev(2), 0)
}

///|
test "ToastQueue stacks pauses on hover and expires on tick" {
  let q = @widget.ToastQueue::new(corner=TopRight, max_visible=2)
  let id1 = q.push("a", duration=2.0)
  let _ = q.push("b", duration=1.0)
  q.set_hovered(id1, true)
  q.tick(1.5)
  assert_eq(q.announcements(), ["a"])
  q.set_hovered(id1, false)
  q.tick(2.5)
  assert_eq(q.announcements(), [])
}
