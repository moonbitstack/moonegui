// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A small structural DSL for the documentation's live lab: indentation builds
/// rows, columns and panels, and every leaf is a `@view.View` constructor. The
/// parser is a demonstrator in the browser glue, not part of the library.
priv struct DslLine {
  indent : Int32
  tokens : Array[String]
}

///|
fn tokenize_dsl(line : String) -> Array[String] {
  let out : Array[String] = []
  let n = line.length()
  let mut i = 0
  while i < n {
    let ch = line[i]
    let code = ch.to_int()
    if code == 32 || code == 9 {
      i += 1
      continue
    }
    if ch == '#' {
      break
    }
    if ch == '"' {
      i += 1
      let start = i
      while i < n && line[i] != '"' {
        i += 1
      }
      if i > start {
        out.push(line[start:i].to_owned())
      } else {
        out.push("")
      }
      if i < n {
        i += 1
      }
    } else {
      let start = i
      while i < n {
        let c = line[i].to_int()
        if c == 32 || c == 9 {
          break
        }
        i += 1
      }
      out.push(line[start:i].to_owned())
    }
  }
  out
}

///|
fn dsl_lines(source : String) -> Array[DslLine] {
  let out : Array[DslLine] = []
  for raw in source.split("\n") {
    let mut indent = 0
    let n = raw.length()
    let mut i = 0
    while i < n {
      let c = raw[i].to_int()
      if c == 32 {
        indent += 1
        i += 1
      } else if c == 9 {
        indent += 2
        i += 1
      } else {
        break
      }
    }
    let tokens = tokenize_dsl(raw.to_owned())
    if tokens.length() > 0 {
      out.push({ indent, tokens, })
    }
  }
  out
}

///|
fn tok_int(tokens : Array[String], at : Int32, fallback : Int32) -> Int32 {
  if at < tokens.length() {
    @string.parse_int(tokens[at]) catch {
      _ => fallback
    }
  } else {
    fallback
  }
}

///|
fn tok_double(tokens : Array[String], at : Int32, fallback : Double) -> Double {
  if at < tokens.length() {
    @string.parse_double(tokens[at]) catch {
      _ => fallback
    }
  } else {
    fallback
  }
}

///|
fn tok_str(tokens : Array[String], at : Int32, fallback : String) -> String {
  if at < tokens.length() {
    tokens[at]
  } else {
    fallback
  }
}

///|
fn tok_bool(tokens : Array[String], at : Int32, fallback : Bool) -> Bool {
  if at < tokens.length() {
    let t = tokens[at].to_lower()
    if t == "true" || t == "on" || t == "1" {
      true
    } else if t == "false" || t == "off" || t == "0" {
      false
    } else {
      fallback
    }
  } else {
    fallback
  }
}

///|
fn next_dsl_tag(auto : Ref[Int32]) -> Int32 {
  let t = auto.val
  auto.val = t + 1
  t
}

///|
fn dsl_tag(tokens : Array[String], at : Int32, auto : Ref[Int32]) -> Int32 {
  if at < tokens.length() {
    let explicit = @string.parse_int(tokens[at]) catch { _ => -1 }
    if explicit > 0 {
      if explicit >= auto.val {
        auto.val = explicit + 1
      }
      return explicit
    }
  }
  next_dsl_tag(auto)
}

///|
fn parse_children(
  lines : Array[DslLine],
  idx : Ref[Int32],
  parent_indent : Int32,
  auto : Ref[Int32],
) -> Array[@view.View] {
  let out : Array[@view.View] = []
  while idx.val < lines.length() && lines[idx.val].indent > parent_indent {
    let level = lines[idx.val].indent
    let block = parse_level(lines, idx, level, auto)
    for item in block {
      out.push(item)
    }
  }
  out
}

///|
fn parse_level(
  lines : Array[DslLine],
  idx : Ref[Int32],
  level : Int32,
  auto : Ref[Int32],
) -> Array[@view.View] {
  let out : Array[@view.View] = []
  while idx.val < lines.length() {
    let cur = lines[idx.val]
    if cur.indent < level {
      break
    }
    if cur.indent > level {
      idx.val += 1
      continue
    }
    idx.val += 1
    out.push(parse_node(cur, lines, idx, auto))
  }
  out
}

///|
fn parse_node(
  line : DslLine,
  lines : Array[DslLine],
  idx : Ref[Int32],
  auto : Ref[Int32],
) -> @view.View {
  let tokens = line.tokens
  let key = tokens[0].to_lower()
  let arg = fn(i : Int32) -> String { tok_str(tokens, i, "") }
  match key {
    "heading" => @view.heading(arg(1))
    "text" => @view.text(arg(1))
    "weak" => @view.weak_text(arg(1))
    "caption" => @view.caption(arg(1))
    "paragraph" => @view.paragraph(arg(1))
    "separator" => @view.separator()
    "space" => @view.space(tok_double(tokens, 1, 8.0))
    "badge" => @view.badge(arg(1))
    "spinner" => @view.spinner(tok_double(tokens, 1, 0.0))
    "progress" =>
      @view.progress(
        @emath.clamp(tok_double(tokens, 1, 0.5), 0.0, 1.0),
        label=arg(2),
      )
    "button" => @view.button(arg(1), @view.Tag::new(dsl_tag(tokens, 2, auto)))
    "accent_button" =>
      @view.accent_button(arg(1), @view.Tag::new(dsl_tag(tokens, 2, auto)))
    "quiet_button" =>
      @view.quiet_button(arg(1), @view.Tag::new(dsl_tag(tokens, 2, auto)))
    "checkbox" =>
      @view.checkbox(
        arg(1),
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        tok_bool(tokens, 3, false),
      )
    "radio" =>
      @view.radio(
        arg(1),
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        tok_bool(tokens, 3, false),
      )
    "switch" =>
      @view.switch(
        @view.Tag::new(dsl_tag(tokens, 1, auto)),
        tok_bool(tokens, 2, false),
      )
    "slider" =>
      @view.slider(
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        @emath.clamp(tok_double(tokens, 1, 0.5), 0.0, 1.0),
        width=180,
      )
    "drag_value" =>
      @view.drag_value(
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        tok_double(tokens, 1, 0.0),
        width=72,
      )
    "edit" =>
      @view.edit(
        arg(1),
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        hint=arg(3),
        width=200,
      )
    "text_area" =>
      @view.text_area(
        arg(1),
        @view.Tag::new(dsl_tag(tokens, 2, auto)),
        rows=tok_int(tokens, 3, 3),
        width=220,
      )
    "hyperlink" =>
      @view.hyperlink(arg(1), @view.Tag::new(dsl_tag(tokens, 2, auto)))
    "panel" => {
      let kids = parse_children(lines, idx, line.indent, auto)
      @view.panel(@view.column(kids), title=arg(1))
    }
    "group" => {
      let kids = parse_children(lines, idx, line.indent, auto)
      @view.group(
        arg(1),
        tok_bool(tokens, 2, true),
        @view.Tag::new(dsl_tag(tokens, 3, auto)),
        @view.column(kids),
      )
    }
    "row" => {
      let kids = parse_children(lines, idx, line.indent, auto)
      @view.row(kids)
    }
    "column" => {
      let kids = parse_children(lines, idx, line.indent, auto)
      @view.column(kids)
    }
    "grid" => {
      let kids = parse_children(lines, idx, line.indent, auto)
      @view.grid(tok_int(tokens, 1, 2), kids)
    }
    _ => @view.text("unparsed: " + tokens[0])
  }
}

///|
/// Compile the DSL text into a `View` tree. Returns `(view, error)` where
/// error is empty on success.
pub fn parse_dsl(source : String) -> (@view.View, String) {
  let lines = dsl_lines(source)
  if lines.length() == 0 {
    return (@view.empty(), "")
  }
  let idx = Ref(0)
  let auto = Ref(1)
  let base = lines[0].indent
  let views = parse_level(lines, idx, base, auto)
  let root = if views.length() == 1 { views[0] } else { @view.column(views) }
  (root, "")
}

///|
/// Apply an interpreter event to the tree that produced it, returning the tree
/// for the next frame. Controls are values, so this is a pure rewrite.
pub fn patch_view(view : @view.View, event : @view.Event) -> @view.View {
  match view {
    @view.View::Button(..) => view
    @view.View::Checkbox(text~, tag~, enabled~, ..) =>
      match event {
        @view.Event::Toggled(tag=t, value=v) if t == tag =>
          @view.View::Checkbox(text~, tag~, value=v, enabled~)
        _ => view
      }
    @view.View::Radio(text~, tag~, enabled~, ..) =>
      match event {
        @view.Event::Toggled(tag=t, value=v) if t == tag =>
          @view.View::Radio(text~, tag~, value=v, enabled~)
        _ => view
      }
    @view.View::Switch(tag~, enabled~, ..) =>
      match event {
        @view.Event::Toggled(tag=t, value=v) if t == tag =>
          @view.View::Switch(tag~, value=v, enabled~)
        _ => view
      }
    @view.View::Slider(tag~, low~, high~, width~, enabled~, ..) =>
      match event {
        @view.Event::Moved(tag=t, value=v) if t == tag =>
          @view.View::Slider(tag~, value=v, low~, high~, width~, enabled~)
        _ => view
      }
    @view.View::DragValue(tag~, low~, high~, speed~, width~, enabled~, ..) =>
      match event {
        @view.Event::Moved(tag=t, value=v) if t == tag =>
          @view.View::DragValue(
            tag~,
            value=v,
            low~,
            high~,
            speed~,
            width~,
            enabled~,
          )
        _ => view
      }
    @view.View::Edit(tag~, hint~, width~, enabled~, ..) =>
      match event {
        @view.Event::Edited(tag=t, text=v) if t == tag =>
          @view.View::Edit(text=v, tag~, hint~, width~, enabled~)
        _ => view
      }
    @view.View::TextArea(tag~, rows~, width~, enabled~, ..) =>
      match event {
        @view.Event::Edited(tag=t, text=v) if t == tag =>
          @view.View::TextArea(text=v, tag~, rows~, width~, enabled~)
        _ => view
      }
    @view.View::Combo(items~, tag~, chosen~, open~, width~) =>
      match event {
        @view.Event::Chosen(tag=t, at~) if t == tag =>
          @view.View::Combo(items~, tag~, chosen=at, open~, width~)
        @view.Event::Opened(tag=t, open=v) if t == tag =>
          @view.View::Combo(items~, tag~, chosen~, open=v, width~)
        _ => view
      }
    @view.View::Tabs(labels~, tag~, ..) =>
      match event {
        @view.Event::Chosen(tag=t, at~) if t == tag =>
          @view.View::Tabs(labels~, tag~, chosen=at)
        _ => view
      }
    @view.View::List(items~, tag~, height~, ..) =>
      match event {
        @view.Event::Chosen(tag=t, at~) if t == tag =>
          @view.View::List(items~, tag~, chosen=at, height~)
        _ => view
      }
    @view.View::Table(columns~, rows~, tag~, width~, ..) =>
      match event {
        @view.Event::Chosen(tag=t, at~) if t == tag =>
          @view.View::Table(columns~, rows~, tag~, chosen=at, width~)
        _ => view
      }
    @view.View::Group(title~, open~, tag~, child~) =>
      match event {
        @view.Event::Toggled(tag=t, value=v) if t == tag =>
          @view.View::Group(title~, open=v, tag~, child~)
        _ =>
          @view.View::Group(title~, open~, tag~, child=patch_view(child, event))
      }
    @view.View::Row(flow~, children~) =>
      @view.View::Row(flow~, children=patch_children(children, event))
    @view.View::Column(flow~, children~) =>
      @view.View::Column(flow~, children=patch_children(children, event))
    @view.View::Grid(columns~, flow~, children~) =>
      @view.View::Grid(
        columns~,
        flow~,
        children=patch_children(children, event),
      )
    @view.View::Panel(title~, tone~, padding~, child~) =>
      @view.View::Panel(title~, tone~, padding~, child=patch_view(child, event))
    @view.View::Scroll(tag~, height~, child~) =>
      @view.View::Scroll(tag~, height~, child=patch_view(child, event))
    @view.View::Sized(bounds~, child~) =>
      @view.View::Sized(bounds~, child=patch_view(child, event))
    _ => view
  }
}

///|
fn patch_children(
  children : Array[@view.View],
  event : @view.Event,
) -> Array[@view.View] {
  children.map(fn(child) { patch_view(child, event) })
}
