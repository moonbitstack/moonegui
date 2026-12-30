// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Screen corner where toast notifications stack.
#derive(Eq, Debug)
pub(all) enum ToastCorner {
  TopLeft
  TopRight
  BottomLeft
  BottomRight
}

///|
/// Semantic tone of a toast notification.
#derive(Eq, Debug)
pub(all) enum ToastTone {
  Info
  Success
  Warn
  Error
}

///|
/// Active toast entry with countdown timer and hover-pause state.
#derive(Eq, Debug)
pub(all) struct ToastItem {
  id : Int32
  message : String
  tone : ToastTone
  mut remaining : Double
  mut hovered : Bool
}

///|
/// Non-blocking stacked notification queue supporting polite a11y announcements.
pub struct ToastQueue {
  corner : ToastCorner
  items : Array[ToastItem]
  mut next_id : Int32
  max_visible : Int32
}

///|
/// Create an empty toast queue anchored at `corner`.
pub fn ToastQueue::new(
  corner~ : ToastCorner = BottomRight,
  max_visible~ : Int32 = 5,
) -> ToastQueue {
  {
    corner,
    items: [],
    next_id: 1,
    max_visible: if max_visible < 1 {
      1
    } else {
      max_visible
    },
  }
}

///|
/// Enqueue a toast notification and return its id.
pub fn ToastQueue::push(
  self : ToastQueue,
  message : String,
  tone~ : ToastTone = Info,
  duration~ : Double = 4.0,
) -> Int32 {
  let id = self.next_id
  self.next_id = id + 1
  self.items.push({ id, message, tone, remaining: duration, hovered: false, })
  while self.items.length() > self.max_visible {
    let _ = self.items.remove(0)
  }
  id
}

///|
/// Pause or resume countdown timer for a hovered toast.
pub fn ToastQueue::set_hovered(
  self : ToastQueue,
  id : Int32,
  hovered : Bool,
) -> Unit {
  for i in 0..<self.items.length() {
    if self.items[i].id == id {
      self.items[i].hovered = hovered
      return
    }
  }
}

///|
/// Advance countdown timers by `dt` seconds and remove expired non-hovered toasts.
pub fn ToastQueue::tick(self : ToastQueue, dt : Double) -> Unit {
  if dt <= 0.0 {
    return
  }
  let mut i = self.items.length() - 1
  while i >= 0 {
    if !self.items[i].hovered {
      self.items[i].remaining = self.items[i].remaining - dt
      if self.items[i].remaining <= 0.0 {
        let _ = self.items.remove(i)
      }
    }
    i = i - 1
  }
}

///|
/// Polite accessibility live-region announcements for currently visible toasts.
pub fn ToastQueue::announcements(self : ToastQueue) -> Array[String] {
  let out : Array[String] = []
  for item in self.items {
    out.push(item.message)
  }
  out
}
