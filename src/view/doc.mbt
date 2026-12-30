// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn split_table_row(line : String) -> Array[String] {
  let trimmed = line.trim().to_owned()
  let inner = if trimmed.has_prefix("|") &&
    trimmed.has_suffix("|") &&
    trimmed.length() >= 2 {
    trimmed[1:trimmed.length() - 1].to_owned()
  } else {
    trimmed
  }
  let cells : Array[String] = []
  for part in inner.split("|") {
    cells.push(part.trim().to_owned())
  }
  cells
}

///|
fn is_table_sep(line : String) -> Bool {
  let t = line.trim().to_owned()
  if !t.contains("-") {
    return false
  }
  for ch in t {
    if ch != '|' && ch != '-' && ch != ':' && ch != ' ' && ch != '\t' {
      return false
    }
  }
  true
}

///|
/// Compile a CommonMark/GFM subset Markdown document (headings, paragraphs,
/// task lists, blockquotes, horizontal rules, GFM tables, and fenced code
/// blocks) into a declarative `moonegui` `View` tree.
pub fn from_markdown(md : String, base_tag~ : Int32 = 1) -> View {
  let lines : Array[String] = []
  for part in md.split("\n") {
    lines.push(part.to_owned())
  }
  let children : Array[View] = []
  let mut next_tag = base_tag
  let mut i = 0
  let n = lines.length()
  while i < n {
    let raw = lines[i]
    let trimmed = raw.trim().to_owned()
    if trimmed.is_empty() {
      i = i + 1
      continue
    }
    if trimmed.has_prefix("```") {
      let code_lines : Array[String] = []
      i = i + 1
      while i < n && !lines[i].trim().has_prefix("```") {
        code_lines.push(lines[i])
        i = i + 1
      }
      if i < n {
        i = i + 1
      }
      let joined = code_lines.join("\n")
      children.push(panel(text(joined)))
      continue
    }
    if trimmed == "---" || trimmed == "***" {
      children.push(separator())
      i = i + 1
      continue
    }
    if trimmed.has_prefix("# ") {
      children.push(heading(trimmed[2:trimmed.length()].trim().to_owned()))
      i = i + 1
      continue
    }
    if trimmed.has_prefix("## ") {
      children.push(heading(trimmed[3:trimmed.length()].trim().to_owned()))
      i = i + 1
      continue
    }
    if trimmed.has_prefix("### ") {
      children.push(heading(trimmed[4:trimmed.length()].trim().to_owned()))
      i = i + 1
      continue
    }
    if trimmed.has_prefix("> ") {
      children.push(
        panel(paragraph(trimmed[2:trimmed.length()].trim().to_owned())),
      )
      i = i + 1
      continue
    }
    if trimmed.has_prefix("- [x] ") || trimmed.has_prefix("- [X] ") {
      let label = trimmed[6:trimmed.length()].trim().to_owned()
      children.push(checkbox(label, Tag::new(next_tag), true))
      next_tag = next_tag + 1
      i = i + 1
      continue
    }
    if trimmed.has_prefix("- [ ] ") {
      let label = trimmed[6:trimmed.length()].trim().to_owned()
      children.push(checkbox(label, Tag::new(next_tag), false))
      next_tag = next_tag + 1
      i = i + 1
      continue
    }
    if trimmed.has_prefix("- ") || trimmed.has_prefix("* ") {
      children.push(
        text("• " + trimmed[2:trimmed.length()].trim().to_owned()),
      )
      i = i + 1
      continue
    }
    if trimmed.contains("|") && i + 1 < n && is_table_sep(lines[i + 1]) {
      let headers = split_table_row(trimmed)
      let row_views : Array[View] = []
      let header_cells : Array[View] = []
      for h in headers {
        header_cells.push(text(h))
      }
      row_views.push(row(header_cells))
      i = i + 2
      while i < n && lines[i].contains("|") && !lines[i].trim().is_empty() {
        let vals = split_table_row(lines[i])
        let cell_views : Array[View] = []
        for v in vals {
          cell_views.push(text(v))
        }
        row_views.push(row(cell_views))
        i = i + 1
      }
      children.push(panel(column(row_views)))
      continue
    }
    children.push(paragraph(trimmed))
    i = i + 1
  }
  if children.is_empty() {
    empty()
  } else if children.length() == 1 {
    children[0]
  } else {
    column(children)
  }
}
