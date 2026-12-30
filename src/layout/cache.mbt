// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Cached layout result keyed by `(id, bounds, gen)` for dirty-subtree memoization.
struct CacheEntry {
  bounds : Bounds
  gen : Int32
  rect : @emath.Rect
}

///|
/// Incremental frame-to-frame layout cache avoiding redundant subtree passes.
pub struct LayoutCache {
  entries : Map[Int64, CacheEntry]
  mut hit_count : Int32
  mut miss_count : Int32
}

///|
pub fn LayoutCache::new() -> LayoutCache {
  { entries: Map([]), hit_count: 0, miss_count: 0, }
}

///|
pub fn LayoutCache::get(
  self : LayoutCache,
  id : Int64,
  bounds : Bounds,
  gen : Int32,
) -> @emath.Rect? {
  match self.entries.get(id) {
    Some(e) if e.bounds == bounds && e.gen == gen => {
      self.hit_count = self.hit_count + 1
      Some(e.rect)
    }
    _ => {
      self.miss_count = self.miss_count + 1
      None
    }
  }
}

///|
pub fn LayoutCache::put(
  self : LayoutCache,
  id : Int64,
  bounds : Bounds,
  gen : Int32,
  rect : @emath.Rect,
) -> Unit {
  self.entries[id] = { bounds, gen, rect, }
}

///|
pub fn LayoutCache::invalidate(self : LayoutCache, id : Int64) -> Unit {
  self.entries.remove(id)
}

///|
pub fn LayoutCache::clear(self : LayoutCache) -> Unit {
  self.entries.clear()
  self.hit_count = 0
  self.miss_count = 0
}

///|
pub fn LayoutCache::hits(self : LayoutCache) -> Int32 {
  self.hit_count
}

///|
pub fn LayoutCache::misses(self : LayoutCache) -> Int32 {
  self.miss_count
}

///|
pub fn LayoutCache::size(self : LayoutCache) -> Int32 {
  self.entries.length()
}
