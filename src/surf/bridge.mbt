// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Convert a `moonegui` `paint.Color` to `moonrgba.Color`.
pub fn color_to_rgba(c : @paint.Color) -> @moonrgba.Color {
  @moonrgba.Color::rgb(c.r, c.g, c.b, alpha=c.a.to_double() / 255.0)
}

///|
/// Convert a `moonrgba.Color` to a `moonegui` `paint.Color`.
pub fn rgba_to_color(c : @moonrgba.Color) -> @paint.Color {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 255.0 + 0.5).to_int()
  @paint.Color::rgba(r, g, b, if a < 0 { 0 } else if a > 255 { 255 } else { a })
}

///|
fn to_math_rect(r : @emath.Rect) -> @moonmath.Rect {
  @moonmath.Rect::new(
    @moonmath.Vec2::new(
      Float::from_double(r.min.x),
      Float::from_double(r.min.y),
    ),
    @moonmath.Vec2::new(
      Float::from_double(r.max.x - r.min.x),
      Float::from_double(r.max.y - r.min.y),
    ),
  )
}

///|
/// Build a `@ctx.Style` from a `moonsurf/ui` `Palette`.
pub fn style_from_palette(p : @ui.Palette) -> @ctx.Style {
  let base = @ctx.dark
  let border = rgba_to_color(p.border)
  {
    ..base,
    text: rgba_to_color(p.text),
    weak_text: rgba_to_color(p.muted),
    background: rgba_to_color(p.bg),
    surface: rgba_to_color(p.surface),
    hovered: rgba_to_color(p.surface_alt),
    active: rgba_to_color(p.accent),
    accent: rgba_to_color(p.accent),
    outline: @paint.Stroke::new(1.0, border),
  }
}

///|
/// Resolve a 4-state `moonsurf/ui` `Theme` into a `@ctx.Style`.
pub fn style_from_theme(
  t : @ui.Theme,
  system_dark~ : Bool = false,
  hour~ : Int32 = 12,
) -> @ctx.Style {
  style_from_palette(t.resolve(system_dark~, hour~))
}

///|
/// Translate clipped `moonegui` shapes into `moonsurf` `DrawCmd`s.
pub fn shapes_to_draw_cmds(
  shapes : Array[@paint.Clipped],
) -> Array[@spec.DrawCmd] {
  let out : Array[@spec.DrawCmd] = Array(capacity=shapes.length())
  let mut active_clip : @emath.Rect? = None
  for item in shapes {
    let want_clip : @emath.Rect? = if item.clip == @paint.unclipped {
      None
    } else {
      Some(item.clip)
    }
    if want_clip != active_clip {
      if active_clip is Some(_) {
        out.push(@spec.DrawCmd::PopClip)
      }
      match want_clip {
        Some(c) => out.push(@spec.DrawCmd::PushClip(to_math_rect(c)))
        None => ()
      }
      active_clip = want_clip
    }
    match item.shape {
      @paint.Shape::Rect(rect~, corner~, fill~, stroke~) => {
        let f = if fill.is_clear() {
          None
        } else {
          Some(@spec.Fill::Solid(color_to_rgba(fill)))
        }
        let s = if stroke.is_empty() {
          None
        } else {
          Some(
            @spec.Stroke::new(color_to_rgba(stroke.color), width=stroke.width),
          )
        }
        out.push(
          @spec.DrawCmd::Rect(
            rect=to_math_rect(rect),
            radius=corner.nw,
            fill=f,
            stroke=s,
          ),
        )
      }
      @paint.Shape::Circle(centre~, radius~, fill~, stroke~) => {
        let f = if fill.is_clear() {
          None
        } else {
          Some(@spec.Fill::Solid(color_to_rgba(fill)))
        }
        let s = if stroke.is_empty() {
          None
        } else {
          Some(
            @spec.Stroke::new(color_to_rgba(stroke.color), width=stroke.width),
          )
        }
        out.push(
          @spec.DrawCmd::Circle(
            cx=centre.x,
            cy=centre.y,
            r=radius,
            fill=f,
            stroke=s,
          ),
        )
      }
      @paint.Shape::Path(points~, closed~, fill~, stroke~) => {
        let ops : Array[@spec.PathOp] = []
        for i in 0..<points.length() {
          let pt = points[i]
          if i == 0 {
            ops.push(@spec.PathOp::MoveTo(pt.x, pt.y))
          } else {
            ops.push(@spec.PathOp::LineTo(pt.x, pt.y))
          }
        }
        if closed && !points.is_empty() {
          ops.push(@spec.PathOp::Close)
        }
        let f = if fill.is_clear() {
          None
        } else {
          Some(@spec.Fill::Solid(color_to_rgba(fill)))
        }
        let s = if stroke.is_empty() {
          None
        } else {
          Some(
            @spec.Stroke::new(color_to_rgba(stroke.color), width=stroke.width),
          )
        }
        out.push(@spec.DrawCmd::Path(ops~, fill=f, stroke=s))
      }
      @paint.Shape::Text(at~, galley~, color~) => {
        let font = match galley.font.family {
          @paint.Family::Mono => "monospace"
          @paint.Family::Sans => "sans-serif"
          @paint.Family::Serif => "serif"
        }
        let rgba = color_to_rgba(color)
        for row in galley.rows {
          out.push(
            @spec.DrawCmd::TextRun(
              x=at.x + row.at.x,
              y=at.y + row.at.y,
              text=row.text,
              size=galley.font.size,
              font~,
              color=rgba,
              align=@spec.Align::Start,
            ),
          )
        }
      }
      @paint.Shape::Image(rect~, name~, tint~) =>
        out.push(
          @spec.DrawCmd::Image(
            id=name,
            dst=to_math_rect(rect),
            opacity=tint.a.to_double() / 255.0,
          ),
        )
    }
  }
  if active_clip is Some(_) {
    out.push(@spec.DrawCmd::PopClip)
  }
  out
}

///|
/// Package a `@ctx.Output` into a `moonsurf` `Frame`.
pub fn output_to_frame(
  out : @ctx.Output,
  vp : @spec.Viewport,
  background~ : @moonrgba.Color = @moonrgba.Color::rgb(18, 18, 22),
  cursor~ : @spec.Cursor = @spec.Cursor::Default,
  title? : String,
  semantic~ : Array[@spec.SemanticNode] = [],
  passes_3d~ : Array[@spec.Pass3D] = [],
  ime_cursor_rect? : @moonmath.Rect,
  host_cmds~ : Array[@spec.HostCmd] = [],
) -> @spec.Frame {
  @spec.Frame::new(
    vp,
    background~,
    cursor~,
    title?,
    semantic~,
    draw=shapes_to_draw_cmds(out.shapes),
    passes_3d~,
    ime_cursor_rect?,
    host_cmds~,
  )
}

///|
fn to_input_mods(m : @spec.Modifiers) -> @input.Mods {
  { ctrl: m.ctrl, alt: m.alt, shift: m.shift, }
}

///|
fn to_input_key(k : @spec.Key) -> @input.Key? {
  match k {
    @spec.Key::Enter => Some(@input.Key::Enter)
    @spec.Key::Tab => Some(@input.Key::Tab)
    @spec.Key::Backspace => Some(@input.Key::Backspace)
    @spec.Key::Delete => Some(@input.Key::Delete)
    @spec.Key::Escape => Some(@input.Key::Escape)
    @spec.Key::Space => Some(@input.Key::Space)
    @spec.Key::Left => Some(@input.Key::Left)
    @spec.Key::Right => Some(@input.Key::Right)
    @spec.Key::Up => Some(@input.Key::Up)
    @spec.Key::Down => Some(@input.Key::Down)
    @spec.Key::Home => Some(@input.Key::Home)
    @spec.Key::End => Some(@input.Key::End)
    @spec.Key::PageUp => Some(@input.Key::PageUp)
    @spec.Key::PageDown => Some(@input.Key::PageDown)
    _ => None
  }
}

///|
/// Translate a `moonsurf` `Event` into a `moonegui` `input.Event`.
pub fn from_moonsurf_event(ev : @spec.Event) -> @input.Event? {
  match ev {
    @spec.Event::Pointer(kind~, x~, y~, button~, mods~) => {
      let at : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Move => Some(@input.Event::PointerMoved(at))
        @spec.PointerKind::Cancel => Some(@input.Event::PointerGone)
        @spec.PointerKind::Down | @spec.PointerKind::Up => {
          let btn = match button {
            Some(@spec.PointerButton::Secondary) => @input.Btn::Secondary
            Some(@spec.PointerButton::Middle) => @input.Btn::Middle
            _ => @input.Btn::Primary
          }
          Some(
            @input.Event::PointerButton(
              at~,
              btn~,
              down=kind == @spec.PointerKind::Down,
              mods=to_input_mods(mods),
            ),
          )
        }
      }
    }
    @spec.Event::Wheel(dx~, dy~, ..) =>
      Some(@input.Event::Scroll({ x: dx, y: dy, }))
    @spec.Event::KeyDown(key~, mods~, repeat~) =>
      match to_input_key(key) {
        Some(k) =>
          Some(@input.Event::KeyDown(key=k, mods=to_input_mods(mods), repeat~))
        None =>
          match key {
            @spec.Key::Char(ch) if !mods.ctrl && !mods.alt =>
              Some(@input.Event::Text(ch.to_string()))
            _ => None
          }
      }
    @spec.Event::KeyUp(key~, mods~) =>
      match to_input_key(key) {
        Some(k) => Some(@input.Event::KeyUp(key=k, mods=to_input_mods(mods)))
        None => None
      }
    @spec.Event::Text(s) => Some(@input.Event::Text(s))
    @spec.Event::ImeCommit(s) => Some(@input.Event::Text(s))
    @spec.Event::Paste(s) => Some(@input.Event::Paste(s))
    @spec.Event::Focus(f) => Some(@input.Event::Focus(f))
    @spec.Event::Touch(kind~, x~, y~, mods~, ..) => {
      let at : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Move => Some(@input.Event::PointerMoved(at))
        @spec.PointerKind::Cancel => Some(@input.Event::PointerGone)
        @spec.PointerKind::Down | @spec.PointerKind::Up =>
          Some(
            @input.Event::PointerButton(
              at~,
              btn=@input.Btn::Primary,
              down=kind == @spec.PointerKind::Down,
              mods=to_input_mods(mods),
            ),
          )
      }
    }
    @spec.Event::KeyPhysical(key~, mods~, down~, repeat~, ..) =>
      match to_input_key(key) {
        Some(k) =>
          if down {
            Some(
              @input.Event::KeyDown(key=k, mods=to_input_mods(mods), repeat~),
            )
          } else {
            Some(@input.Event::KeyUp(key=k, mods=to_input_mods(mods)))
          }
        None =>
          match key {
            @spec.Key::Char(ch) if down && !mods.ctrl && !mods.alt =>
              Some(@input.Event::Text(ch.to_string()))
            _ => None
          }
      }
    @spec.Event::PointerInput(kind~, x~, y~, button~, mods~, ..) => {
      let at : @emath.Vec2 = { x, y, }
      match kind {
        @spec.PointerKind::Move => Some(@input.Event::PointerMoved(at))
        @spec.PointerKind::Cancel => Some(@input.Event::PointerGone)
        @spec.PointerKind::Down | @spec.PointerKind::Up => {
          let btn = match button {
            Some(@spec.PointerButton::Secondary) => @input.Btn::Secondary
            Some(@spec.PointerButton::Middle) => @input.Btn::Middle
            _ => @input.Btn::Primary
          }
          Some(
            @input.Event::PointerButton(
              at~,
              btn~,
              down=kind == @spec.PointerKind::Down,
              mods=to_input_mods(mods),
            ),
          )
        }
      }
    }
    @spec.Event::Gesture(kind~, ..) =>
      match kind {
        @spec.GestureKind::Pan(dx~, dy~) =>
          Some(@input.Event::Scroll({ x: dx, y: dy, }))
        @spec.GestureKind::Pinch(..) | @spec.GestureKind::Rotate(..) => None
      }
    @spec.Event::ImePreedit(..)
    | @spec.Event::ImeEnabled
    | @spec.Event::ImeDisabled
    | @spec.Event::FileDrop(..)
    | @spec.Event::DragHover(..)
    | @spec.Event::DragLeave
    | @spec.Event::Resize(_)
    | @spec.Event::ThemeChanged(_)
    | @spec.Event::CloseRequested
    | @spec.Event::Tick(_) => None
  }
}

///|
/// Translate a `moonsurf` `RawInput` into a `moonegui` `input.Raw`.
pub fn from_moonsurf_input(raw : @spec.RawInput) -> @input.Raw {
  let events : Array[@input.Event] = []
  for ev in raw.events {
    match from_moonsurf_event(ev) {
      Some(mapped) => events.push(mapped)
      None => ()
    }
  }
  {
    screen: {
      min: { x: 0.0, y: 0.0, },
      max: { x: raw.viewport.width, y: raw.viewport.height, },
    },
    events,
    time: raw.now,
    dt: raw.dt,
    focused: raw.viewport.focused,
  }
}
