// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "UndoRing push undo redo and branch truncation" {
  let ring : @mem.UndoRing[Int32] = @mem.UndoRing::new(limit=3)
  assert_false(ring.can_undo())
  ring.push(1)
  ring.push(2)
  ring.push(3)
  assert_eq(ring.current(), Some(3))
  assert_eq(ring.undo(), Some(2))
  assert_eq(ring.undo(), Some(1))
  assert_eq(ring.undo(), None)
  assert_eq(ring.redo(), Some(2))
  ring.push(9)
  assert_false(ring.can_redo())
  assert_eq(ring.current(), Some(9))
  ring.push(10)
  assert_eq(ring.len(), 3)
  assert_eq(ring.current(), Some(10))
}
