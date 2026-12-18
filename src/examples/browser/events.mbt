// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The text protocol between the page's event listeners and the compiled
/// engine. One line is one host event:
///
///   m x y                 pointer moved
///   d x y button mods     pointer button down
///   u x y button mods     pointer button up
///   g                     pointer left the surface
///   s dx dy               wheel scrolled
///   kd key mods repeat    key down
///   ku key mods           key up
///   t text                composed text
///   p text                pasted text
///   f 0|1                 focus lost / gained
///
/// `mods` is a bit set: 1 shift, 2 ctrl, 4 alt, 8 meta. A key is a named key
/// (`Enter`, `Space`, `Backspace`, `Delete`, `Escape`, `Tab`, `Left`, `Right`,
/// `Up`, `Down`, `Home`, `End`, `PageUp`, `PageDown`) or `Char:<c>`.
fn fields_of(line : String) -> Array[String] {
  let out : Array[String] = []
  let n = line.length()
  let mut start = 0
  for i in 0..<n {
    if line[i].to_int() == 32 {
      if i > start {
        out.push(line[start:i].to_owned())
      }
      start = i + 1
    }
  }
  if n > start {
    out.push(line[start:n].to_owned())
  }
  out
}

///|
fn number_at(fields : Array[String], at : Int32) -> Double {
  if at < fields.length() {
    @string.parse_double(fields[at]) catch {
      _ => 0.0
    }
  } else {
    0.0
  }
}

///|
fn int_at(fields : Array[String], at : Int32) -> Int32 {
  if at < fields.length() {
    @string.parse_int(fields[at]) catch {
      _ => 0
    }
  } else {
    0
  }
}

///|
fn mods_of(bits : Int32) -> @spec.Modifiers {
  @spec.Modifiers::new(
    shift=(bits & 1) != 0,
    ctrl=(bits & 2) != 0,
    alt=(bits & 4) != 0,
    meta=(bits & 8) != 0,
  )
}

///|
fn button_of(which : Int32) -> @spec.PointerButton {
  if which == 1 {
    @spec.PointerButton::Secondary
  } else if which == 2 {
    @spec.PointerButton::Middle
  } else if which > 2 {
    @spec.PointerButton::Aux(which)
  } else {
    @spec.PointerButton::Primary
  }
}

///|
fn key_of(token : String) -> @spec.Key? {
  match token {
    "Enter" => Some(@spec.Key::Enter)
    "Tab" => Some(@spec.Key::Tab)
    "Backspace" => Some(@spec.Key::Backspace)
    "Delete" => Some(@spec.Key::Delete)
    "Escape" => Some(@spec.Key::Escape)
    "Space" => Some(@spec.Key::Space)
    "Left" => Some(@spec.Key::Left)
    "Right" => Some(@spec.Key::Right)
    "Up" => Some(@spec.Key::Up)
    "Down" => Some(@spec.Key::Down)
    "Home" => Some(@spec.Key::Home)
    "End" => Some(@spec.Key::End)
    "PageUp" => Some(@spec.Key::PageUp)
    "PageDown" => Some(@spec.Key::PageDown)
    _ =>
      if token.has_prefix("Char:") && token.length() >= 6 {
        Some(@spec.Key::Char(token[5].to_int().unsafe_to_char()))
      } else {
        None
      }
  }
}

///|
/// Translate one protocol line into zero or more `moonsurf` events.
pub fn decode_line(line : String) -> Array[@spec.Event] {
  let out : Array[@spec.Event] = []
  let fields = fields_of(line)
  if fields.length() == 0 {
    return out
  }
  match fields[0] {
    "m" =>
      out.push(
        @spec.Event::Pointer(
          kind=@spec.PointerKind::Move,
          x=number_at(fields, 1),
          y=number_at(fields, 2),
          button=None,
          mods=@spec.Modifiers::none(),
        ),
      )
    "d" =>
      out.push(
        @spec.Event::Pointer(
          kind=@spec.PointerKind::Down,
          x=number_at(fields, 1),
          y=number_at(fields, 2),
          button=Some(button_of(int_at(fields, 3))),
          mods=mods_of(int_at(fields, 4)),
        ),
      )
    "u" =>
      out.push(
        @spec.Event::Pointer(
          kind=@spec.PointerKind::Up,
          x=number_at(fields, 1),
          y=number_at(fields, 2),
          button=Some(button_of(int_at(fields, 3))),
          mods=mods_of(int_at(fields, 4)),
        ),
      )
    "g" =>
      out.push(
        @spec.Event::Pointer(
          kind=@spec.PointerKind::Cancel,
          x=0.0,
          y=0.0,
          button=None,
          mods=@spec.Modifiers::none(),
        ),
      )
    "s" =>
      out.push(
        @spec.Event::Wheel(
          dx=number_at(fields, 1),
          dy=number_at(fields, 2),
          x=0.0,
          y=0.0,
          mods=@spec.Modifiers::none(),
        ),
      )
    "kd" => {
      let token = if fields.length() > 1 { fields[1] } else { "" }
      let mods = mods_of(int_at(fields, 2))
      let repeat = int_at(fields, 3) != 0
      match key_of(token) {
        Some(key) => {
          out.push(@spec.Event::KeyDown(key~, mods~, repeat~))
          if token == "Space" && !mods.ctrl && !mods.alt {
            out.push(@spec.Event::Text(" "))
          }
        }
        None => ()
      }
    }
    "ku" => {
      let token = if fields.length() > 1 { fields[1] } else { "" }
      let mods = mods_of(int_at(fields, 2))
      match key_of(token) {
        Some(key) => out.push(@spec.Event::KeyUp(key~, mods~))
        None => ()
      }
    }
    "t" => {
      // Rebuild the remainder so spaces inside composed text survive.
      let text = if fields.length() > 1 {
        let joined = StringBuilder()
        for i in 1..<fields.length() {
          if i > 1 {
            joined.write_string(" ")
          }
          joined.write_string(fields[i])
        }
        joined.to_string()
      } else {
        ""
      }
      if text != "" {
        out.push(@spec.Event::Text(text))
      }
    }
    "p" => {
      let text = if fields.length() > 1 {
        let joined = StringBuilder()
        for i in 1..<fields.length() {
          if i > 1 {
            joined.write_string(" ")
          }
          joined.write_string(fields[i])
        }
        joined.to_string()
      } else {
        ""
      }
      if text != "" {
        out.push(@spec.Event::Paste(text))
      }
    }
    "f" => out.push(@spec.Event::Focus(int_at(fields, 1) != 0))
    _ => ()
  }
  out
}
