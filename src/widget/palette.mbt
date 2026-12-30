// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Registered command item in a `CommandPalette`.
#derive(Eq, Debug)
pub(all) struct PaletteItem {
  id : String
  label : String
  shortcut : String?
  mru_rank : Int32
}

///|
/// Ranked fuzzy match result with UTF-16-safe character match indices.
#derive(Eq, Debug)
pub(all) struct PaletteMatch {
  item : PaletteItem
  score : Int32
  indices : Array[Int32]
}

///|
/// Subsequence fuzzy match scoring that never splits UTF-16 surrogate pairs.
/// Returns `None` when `query` is not a subsequence of `candidate`.
pub fn fuzzy_match(
  query : String,
  candidate : String,
) -> (Int32, Array[Int32])? {
  if query.is_empty() {
    return Some((0, []))
  }
  let q = query.to_lower().to_array()
  let c = candidate.to_lower().to_array()
  let indices : Array[Int32] = []
  let mut qi = 0
  let mut ci = 0
  let mut score = 0
  let mut prev_match = -2
  while qi < q.length() && ci < c.length() {
    if q[qi] == c[ci] {
      indices.push(ci)
      score = score + 10
      if ci == prev_match + 1 {
        score = score + 6
      }
      if ci == 0 || c[ci - 1] == ' ' || c[ci - 1] == '_' || c[ci - 1] == '-' {
        score = score + 8
      }
      prev_match = ci
      qi = qi + 1
    }
    ci = ci + 1
  }
  if qi == q.length() {
    Some((score - (c.length() - q.length()), indices))
  } else {
    None
  }
}

///|
/// Fuzzy-searchable command palette with MRU boosting and keyboard selection.
pub struct CommandPalette {
  items : Array[PaletteItem]
  mut query : String
  mut selected : Int32
  mut open : Bool
}

///|
/// Create a `CommandPalette` over `items`.
pub fn CommandPalette::new(
  items : Array[PaletteItem],
  open~ : Bool = false,
) -> CommandPalette {
  { items, query: "", selected: 0, open, }
}

///|
/// Return matching items sorted by descending fuzzy + MRU score.
pub fn CommandPalette::filter(
  self : CommandPalette,
  query : String,
) -> Array[PaletteMatch] {
  self.query = query
  let out : Array[PaletteMatch] = []
  for item in self.items {
    match fuzzy_match(query, item.label) {
      Some((base, indices)) =>
        out.push({ item, score: base + item.mru_rank * 4, indices, })
      None => ()
    }
  }
  out.sort_by(fn(a, b) { b.score.compare(a.score) })
  self.selected = 0
  out
}

///|
/// Set palette visibility.
pub fn CommandPalette::set_open(self : CommandPalette, open : Bool) -> Unit {
  self.open = open
}

///|
/// Move selection down in a filtered list of length `count`.
pub fn CommandPalette::select_next(
  self : CommandPalette,
  count : Int32,
) -> Int32 {
  if count <= 0 {
    return 0
  }
  self.selected = (self.selected + 1) % count
  self.selected
}

///|
/// Move selection up in a filtered list of length `count`.
pub fn CommandPalette::select_prev(
  self : CommandPalette,
  count : Int32,
) -> Int32 {
  if count <= 0 {
    return 0
  }
  self.selected = if self.selected <= 0 { count - 1 } else { self.selected - 1 }
  self.selected
}
