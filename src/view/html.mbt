// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn attr_of(el : @moonxml.Element, key : String) -> String? {
  for pair in el.attrs {
    if pair.0 == key {
      return Some(pair.1)
    }
  }
  None
}

///|
fn parse_i32_attr(
  el : @moonxml.Element,
  key : String,
  fallback : Int32,
) -> Int32 {
  match attr_of(el, key) {
    Some(s) => @string.parse_int(s) catch { _ => fallback }
    None => fallback
  }
}

///|
fn text_content(el : @moonxml.Element) -> String {
  let sb = StringBuilder()
  for ch in el.children {
    match ch {
      @moonxml.Node::TextNode(t) | @moonxml.Node::CDataNode(t) =>
        sb.write_string(t)
      @moonxml.Node::ElementNode(sub) => sb.write_string(text_content(sub))
      _ => ()
    }
  }
  sb.to_string().trim().to_owned()
}

///|
fn convert_element(el : @moonxml.Element, next_tag : Ref[Int32]) -> View {
  let name = el.name.to_lower()
  let alloc_tag = fn() -> Tag {
    let explicit = parse_i32_attr(el, "data-tag", -1)
    if explicit >= 0 {
      Tag::new(explicit)
    } else {
      let t = next_tag.val
      next_tag.val = t + 1
      Tag::new(t)
    }
  }
  match name {
    "h1" | "h2" | "h3" => heading(text_content(el))
    "p" => paragraph(text_content(el))
    "span" | "label" => text(text_content(el))
    "hr" => separator()
    "textarea" => {
      let rows = parse_i32_attr(el, "rows", 3)
      let tag = alloc_tag()
      text_area(text_content(el), tag, rows~)
    }
    "table" => {
      let columns : Array[String] = []
      let rows_data : Array[Array[String]] = []
      fn collect_rows(parent : @moonxml.Element) -> Unit {
        for ch in parent.children {
          match ch {
            @moonxml.Node::ElementNode(sub) => {
              let sn = sub.name.to_lower()
              if sn == "thead" || sn == "tbody" {
                collect_rows(sub)
              } else if sn == "tr" {
                let cells : Array[String] = []
                let mut is_head = false
                for td in sub.children {
                  match td {
                    @moonxml.Node::ElementNode(cell) => {
                      let cn = cell.name.to_lower()
                      if cn == "th" {
                        is_head = true
                        cells.push(text_content(cell))
                      } else if cn == "td" {
                        cells.push(text_content(cell))
                      }
                    }
                    _ => ()
                  }
                }
                if is_head && columns.is_empty() {
                  for c in cells {
                    columns.push(c)
                  }
                } else if !cells.is_empty() {
                  rows_data.push(cells)
                }
              }
            }
            _ => ()
          }
        }
      }
      collect_rows(el)
      table(columns, rows_data, alloc_tag(), -1)
    }
    "button" => {
      let label = text_content(el)
      let cls = attr_of(el, "class").unwrap_or("")
      let kind = attr_of(el, "data-kind").unwrap_or("")
      let tag = alloc_tag()
      if cls.contains("accent") || kind == "accent" {
        accent_button(label, tag)
      } else if cls.contains("quiet") || kind == "quiet" {
        quiet_button(label, tag)
      } else {
        button(label, tag)
      }
    }
    "input" => {
      let typ = attr_of(el, "type").unwrap_or("text").to_lower()
      let tag = alloc_tag()
      match typ {
        "checkbox" => {
          let label = attr_of(el, "data-label").unwrap_or(
            attr_of(el, "aria-label").unwrap_or(""),
          )
          let checked = attr_of(el, "checked") is Some(_)
          checkbox(label, tag, checked)
        }
        "range" => {
          let val = match attr_of(el, "value") {
            Some(s) => @string.parse_double(s) catch { _ => 0.5 }
            None => 0.5
          }
          let low = match attr_of(el, "min") {
            Some(s) => @string.parse_double(s) catch { _ => 0.0 }
            None => 0.0
          }
          let high = match attr_of(el, "max") {
            Some(s) => @string.parse_double(s) catch { _ => 1.0 }
            None => 1.0
          }
          slider(tag, val, low~, high~)
        }
        _ => {
          let val = attr_of(el, "value").unwrap_or("")
          let hint = attr_of(el, "placeholder").unwrap_or("")
          edit(val, tag, hint~)
        }
      }
    }
    _ => {
      let children : Array[View] = []
      for ch in el.children {
        match ch {
          @moonxml.Node::ElementNode(sub) =>
            children.push(convert_element(sub, next_tag))
          @moonxml.Node::TextNode(t) => {
            let trimmed = t.trim().to_owned()
            if !trimmed.is_empty() {
              children.push(text(trimmed))
            }
          }
          _ => ()
        }
      }
      if children.is_empty() {
        return empty()
      }
      let style = attr_of(el, "style").unwrap_or("").to_lower()
      let cls = attr_of(el, "class").unwrap_or("").to_lower()
      if style.contains("display: grid") ||
        style.contains("display:grid") ||
        cls.contains("grid") {
        let cols = parse_i32_attr(el, "data-cols", 2)
        grid(cols, children)
      } else if style.contains("flex-direction: row") ||
        style.contains("flex-direction:row") ||
        cls.contains("row") {
        row(children)
      } else if name == "html" || name == "body" {
        if children.length() == 1 {
          children[0]
        } else {
          column(children)
        }
      } else {
        column(children)
      }
    }
  }
}

///|
/// Compile an HTML+CSS-subset fragment into a declarative `moonegui` `View` tree
/// using `moonxml/html`.
pub fn from_html(html : String, base_tag~ : Int32 = 1) -> View {
  let doc = @html.loads_fragment(html)
  let next_tag = Ref(base_tag)
  match doc.document_element() {
    Some(root) => convert_element(root, next_tag)
    None => empty()
  }
}
