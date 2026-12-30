// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Kind of top-layer floating overlay.
#derive(Eq, Debug)
pub(all) enum OverlayKind {
  Modal
  Popover
  Tooltip
  ContextMenu
  MenuBar
}

///|
/// State for a top-layer floating overlay with focus-trap and dismissal rules.
#derive(Eq, Debug)
pub(all) struct OverlayEntry {
  key : String
  kind : OverlayKind
  rect : @emath.Rect
  mut open : Bool
  trap_focus : Bool
}

///|
/// Top-layer overlay stack preserving painter z-order and focus trapping.
pub struct OverlayStack {
  entries : Array[OverlayEntry]
}

///|
/// Create an empty overlay stack.
pub fn OverlayStack::new() -> OverlayStack {
  { entries: [], }
}

///|
/// Push a floating overlay anchored to `anchor` within `viewport` using
/// 12-placement Floating UI flip/shift positioning.
pub fn OverlayStack::push_anchored(
  self : OverlayStack,
  key : String,
  kind : OverlayKind,
  anchor : @emath.Rect,
  popup_size : @emath.Vec2,
  viewport : @emath.Rect,
  placement~ : @hit.Placement12 = BottomStart,
  offset~ : Double = 4.0,
) -> @emath.Rect {
  let rect = @hit.place_overlay12(
    anchor,
    popup_size,
    viewport,
    placement~,
    offset~,
  )
  let trap = match kind {
    Modal => true
    _ => false
  }
  self.entries.push({ key, kind, rect, open: true, trap_focus: trap, })
  rect
}

///|
/// Dismiss the topmost overlay on `Escape`. Returns true if one was closed.
pub fn OverlayStack::dismiss_top(self : OverlayStack) -> Bool {
  if self.entries.is_empty() {
    return false
  }
  let _ = self.entries.pop()
  true
}

///|
/// Dismiss topmost overlays when clicking outside their bounds.
pub fn OverlayStack::dismiss_outside(
  self : OverlayStack,
  point : @emath.Vec2,
) -> Int32 {
  let mut closed = 0
  while !self.entries.is_empty() {
    let top = self.entries[self.entries.length() - 1]
    if top.rect.contains(point) {
      break
    }
    let _ = self.entries.pop()
    closed = closed + 1
  }
  closed
}

///|
/// True when any open overlay traps keyboard `Tab` focus.
pub fn OverlayStack::has_focus_trap(self : OverlayStack) -> Bool {
  for e in self.entries {
    if e.open && e.trap_focus {
      return true
    }
  }
  false
}

///|
/// Advance focus index inside a trapped modal cyclically.
pub fn trap_tab_next(
  current : Int32,
  count : Int32,
  shift~ : Bool = false,
) -> Int32 {
  if count <= 0 {
    return 0
  }
  if shift {
    if current <= 0 {
      count - 1
    } else {
      current - 1
    }
  } else {
    (current + 1) % count
  }
}

///|
/// Keyboard navigation helper for `ContextMenu` / `MenuBar` item lists.
pub struct MenuState {
  items : Array[String]
  mut active : Int32
  mut open : Bool
}

///|
/// Create a menu state with the given item labels.
pub fn MenuState::new(items : Array[String], open~ : Bool = false) -> MenuState {
  { items, active: 0, open, }
}

///|
/// Set menu open visibility.
pub fn MenuState::set_open(self : MenuState, open : Bool) -> Unit {
  self.open = open
}

///|
/// Move active highlight down (wrapping).
pub fn MenuState::next(self : MenuState) -> Int32 {
  let n = self.items.length()
  if n == 0 {
    return 0
  }
  self.active = (self.active + 1) % n
  self.active
}

///|
/// Move active highlight up (wrapping).
pub fn MenuState::prev(self : MenuState) -> Int32 {
  let n = self.items.length()
  if n == 0 {
    return 0
  }
  self.active = if self.active <= 0 { n - 1 } else { self.active - 1 }
  self.active
}

///|
/// Select first item whose label starts with `ch` (ASCII case-insensitive).
pub fn MenuState::jump_char(self : MenuState, ch : Char) -> Int32? {
  let needle = ch.to_ascii_lowercase()
  for i, label in self.items {
    if !label.is_empty() {
      let first = label.to_array()[0].to_ascii_lowercase()
      if first == needle {
        self.active = i
        return Some(i)
      }
    }
  }
  None
}
