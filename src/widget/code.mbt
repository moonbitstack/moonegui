// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Line/column cursor position in a `CodeEditor` buffer.
#derive(Eq, Debug)
pub(all) struct CursorPos {
  line : Int32
  col : Int32
}

///|
/// Foldable line range `[start_line, end_line]`.
#derive(Eq, Debug)
pub(all) struct FoldRange {
  start_line : Int32
  end_line : Int32
}

///|
/// Active CJK IME preedit composition state.
#derive(Eq, Debug)
pub(all) struct ImePreedit {
  text : String
  cursor_offset : Int32
}

///|
/// Multi-cursor syntax-highlighted code editor state with undo history and IME preedit.
pub struct CodeEditor {
  mut text : String
  line_starts : Array[Int32]
  cursors : Array[Int32]
  undo_stack : Array[String]
  redo_stack : Array[String]
  folds : Array[FoldRange]
  mut preedit : ImePreedit?
  mut char_width : Double
  mut line_height : Double
}

///|
/// Create a `CodeEditor` initialized with `initial`.
pub fn CodeEditor::new(
  initial : String,
  char_width~ : Double = 8.0,
  line_height~ : Double = 18.0,
) -> CodeEditor {
  let ed : CodeEditor = {
    text: initial,
    line_starts: [],
    cursors: [0],
    undo_stack: [],
    redo_stack: [],
    folds: [],
    preedit: None,
    char_width,
    line_height,
  }
  ed.reindex()
  ed
}

///|
/// Rebuild line-start byte/char offset index.
pub fn CodeEditor::reindex(self : CodeEditor) -> Unit {
  self.line_starts.clear()
  self.line_starts.push(0)
  let chars = self.text.to_array()
  for i, ch in chars {
    if ch == '\n' {
      self.line_starts.push(i + 1)
    }
  }
}

///|
/// Number of lines in the buffer.
pub fn CodeEditor::line_count(self : CodeEditor) -> Int32 {
  self.line_starts.length()
}

///|
/// Add an additional cursor offset (clamped and deduplicated).
pub fn CodeEditor::add_cursor(self : CodeEditor, offset : Int32) -> Unit {
  let max_o = self.text.length()
  let clamped = if offset < 0 {
    0
  } else if offset > max_o {
    max_o
  } else {
    offset
  }
  if !self.cursors.contains(clamped) {
    self.cursors.push(clamped)
  }
}

///|
/// Convert a linear offset to `(line, col)`.
pub fn CodeEditor::offset_to_pos(
  self : CodeEditor,
  offset : Int32,
) -> CursorPos {
  let max_o = self.text.length()
  let o = if offset < 0 { 0 } else if offset > max_o { max_o } else { offset }
  let mut line = 0
  for i, start in self.line_starts {
    if start <= o {
      line = i
    } else {
      break
    }
  }
  { line, col: o - self.line_starts[line], }
}

///|
/// Insert `s` simultaneously at every cursor (descending order so offsets stay valid).
pub fn CodeEditor::insert_all(self : CodeEditor, s : String) -> Unit {
  self.undo_stack.push(self.text)
  self.redo_stack.clear()
  let sorted = self.cursors.copy()
  sorted.sort()
  sorted.rev_in_place()
  let mut buf = self.text
  for pos in sorted {
    let clamped = if pos < 0 {
      0
    } else if pos > buf.length() {
      buf.length()
    } else {
      pos
    }
    buf = buf[0:clamped].to_owned() + s + buf[clamped:buf.length()].to_owned()
  }
  self.text = buf
  let delta = s.length()
  self.cursors.sort()
  for i in 0..<self.cursors.length() {
    self.cursors[i] = self.cursors[i] + (i + 1) * delta
  }
  self.reindex()
}

///|
/// Undo last edit if available.
pub fn CodeEditor::undo(self : CodeEditor) -> Bool {
  match self.undo_stack.pop() {
    Some(prev) => {
      self.redo_stack.push(self.text)
      self.text = prev
      self.reindex()
      true
    }
    None => false
  }
}

///|
/// Redo last undone edit if available.
pub fn CodeEditor::redo(self : CodeEditor) -> Bool {
  match self.redo_stack.pop() {
    Some(next) => {
      self.undo_stack.push(self.text)
      self.text = next
      self.reindex()
      true
    }
    None => false
  }
}

///|
/// Highlight buffer text using any pluggable `&@text.Highlighter`.
pub fn CodeEditor::highlight(
  self : CodeEditor,
  hl : &@text.Highlighter,
) -> Array[@text.Span] {
  hl.highlight(self.text)
}

///|
/// Compute the matching closing/opening bracket offset for `offset`, if any.
pub fn CodeEditor::match_bracket(self : CodeEditor, offset : Int32) -> Int32? {
  let chars = self.text.to_array()
  if offset < 0 || offset >= chars.length() {
    return None
  }
  let ch = chars[offset]
  let (open_ch, close_ch, forward) = match ch {
    '(' => ('(', ')', true)
    '[' => ('[', ']', true)
    '{' => ('{', '}', true)
    ')' => ('(', ')', false)
    ']' => ('[', ']', false)
    '}' => ('{', '}', false)
    _ => return None
  }
  let mut depth = 0
  let mut i = offset
  while i >= 0 && i < chars.length() {
    if chars[i] == open_ch {
      depth = depth + 1
    } else if chars[i] == close_ch {
      depth = depth - 1
    }
    if depth == 0 {
      return Some(i)
    }
    i = if forward { i + 1 } else { i - 1 }
  }
  None
}

///|
/// Set or clear active CJK IME preedit composition.
pub fn CodeEditor::set_preedit(
  self : CodeEditor,
  preedit : ImePreedit?,
) -> Unit {
  self.preedit = preedit
}

///|
/// Update monospace cell metrics used for cursor/IME anchor geometry.
pub fn CodeEditor::set_metrics(
  self : CodeEditor,
  char_width : Double,
  line_height : Double,
) -> Unit {
  self.char_width = if char_width > 1.0 { char_width } else { 1.0 }
  self.line_height = if line_height > 1.0 { line_height } else { 1.0 }
}

///|
/// Compute the IME candidate window anchor rectangle below the primary cursor.
pub fn CodeEditor::ime_cursor_rect(
  self : CodeEditor,
  origin : @emath.Vec2,
) -> @emath.Rect {
  let primary = if self.cursors.is_empty() { 0 } else { self.cursors[0] }
  let pos = self.offset_to_pos(primary)
  let pre_len = match self.preedit {
    Some(p) => p.cursor_offset
    None => 0
  }
  let x = origin.x + (pos.col + pre_len).to_double() * self.char_width
  let y = origin.y + pos.line.to_double() * self.line_height
  @emath.Rect::at({ x, y, }, { x: 2.0, y: self.line_height, })
}
