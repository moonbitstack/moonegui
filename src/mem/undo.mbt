// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Bounded undo/redo ring storing immutable state snapshots.
pub struct UndoRing[T] {
  items : Array[T]
  limit : Int32
  mut cursor : Int32
}

///|
/// Create an empty undo ring holding at most `limit` snapshots (minimum 1).
pub fn[T] UndoRing::new(limit~ : Int32 = 64) -> UndoRing[T] {
  let cap = if limit < 1 { 1 } else { limit }
  { items: [], limit: cap, cursor: -1, }
}

///|
/// Record a new snapshot, discarding any redo branch ahead of the cursor.
pub fn[T] UndoRing::push(self : UndoRing[T], value : T) -> Unit {
  while self.items.length() > self.cursor + 1 {
    let _ = self.items.pop()
  }
  self.items.push(value)
  if self.items.length() > self.limit {
    let _ = self.items.remove(0)
  }
  self.cursor = self.items.length() - 1
}

///|
/// Number of snapshots retained.
pub fn[T] UndoRing::len(self : UndoRing[T]) -> Int32 {
  self.items.length()
}

///|
/// True when at least one earlier snapshot is available.
pub fn[T] UndoRing::can_undo(self : UndoRing[T]) -> Bool {
  self.cursor > 0
}

///|
/// True when at least one later snapshot is available.
pub fn[T] UndoRing::can_redo(self : UndoRing[T]) -> Bool {
  self.cursor >= 0 && self.cursor + 1 < self.items.length()
}

///|
/// Step backward one snapshot if possible and return it.
pub fn[T] UndoRing::undo(self : UndoRing[T]) -> T? {
  if !self.can_undo() {
    return None
  }
  self.cursor = self.cursor - 1
  Some(self.items[self.cursor])
}

///|
/// Step forward one snapshot if possible and return it.
pub fn[T] UndoRing::redo(self : UndoRing[T]) -> T? {
  if !self.can_redo() {
    return None
  }
  self.cursor = self.cursor + 1
  Some(self.items[self.cursor])
}

///|
/// Current snapshot at cursor, if non-empty.
pub fn[T] UndoRing::current(self : UndoRing[T]) -> T? {
  if self.cursor >= 0 && self.cursor < self.items.length() {
    Some(self.items[self.cursor])
  } else {
    None
  }
}

///|
/// Remove all snapshots.
pub fn[T] UndoRing::clear(self : UndoRing[T]) -> Unit {
  self.items.clear()
  self.cursor = -1
}
