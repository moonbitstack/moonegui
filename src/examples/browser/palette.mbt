// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The visual vocabulary shared by every canvas scene: warm drafting paper and
/// graphite ink in light mode, carbon instrument plate and phosphor ink in dark
/// mode, with vermilion, teal and ochre as the only signal colours.
pub struct Look {
  dark : Bool
  bg : @paint.Color
  panel : @paint.Color
  inset : @paint.Color
  ink : @paint.Color
  muted : @paint.Color
  faint : @paint.Color
  rule : @paint.Color
  accent : @paint.Color
  teal : @paint.Color
  ochre : @paint.Color
  good : @paint.Color
  paper : @paint.Color
  paper_ink : @paint.Color
  shadow : @paint.Color
}

///|
pub fn look_of(dark : Bool) -> Look {
  if dark {
    {
      dark: true,
      bg: @paint.Color::rgb(14, 18, 18),
      panel: @paint.Color::rgb(23, 28, 28),
      inset: @paint.Color::rgb(18, 22, 22),
      ink: @paint.Color::rgb(241, 234, 219),
      muted: @paint.Color::rgb(143, 151, 143),
      faint: @paint.Color::rgb(86, 97, 94),
      rule: @paint.Color::rgb(52, 62, 60),
      accent: @paint.Color::rgb(255, 106, 61),
      teal: @paint.Color::rgb(85, 214, 194),
      ochre: @paint.Color::rgb(231, 195, 90),
      good: @paint.Color::rgb(139, 196, 106),
      paper: @paint.Color::rgb(232, 225, 207),
      paper_ink: @paint.Color::rgb(31, 29, 25),
      shadow: @paint.Color::rgba(0, 0, 0, 90),
    }
  } else {
    {
      dark: false,
      bg: @paint.Color::rgb(243, 239, 230),
      panel: @paint.Color::rgb(250, 247, 239),
      inset: @paint.Color::rgb(236, 231, 219),
      ink: @paint.Color::rgb(27, 26, 23),
      muted: @paint.Color::rgb(103, 98, 86),
      faint: @paint.Color::rgb(168, 161, 146),
      rule: @paint.Color::rgb(203, 196, 180),
      accent: @paint.Color::rgb(213, 74, 35),
      teal: @paint.Color::rgb(37, 129, 119),
      ochre: @paint.Color::rgb(178, 134, 24),
      good: @paint.Color::rgb(72, 128, 72),
      paper: @paint.Color::rgb(253, 251, 244),
      paper_ink: @paint.Color::rgb(29, 27, 23),
      shadow: @paint.Color::rgba(42, 36, 22, 46),
    }
  }
}

///|
pub fn style_of(dark : Bool) -> @ctx.Style {
  let l = look_of(dark)
  if dark {
    {
      spacing: { x: 10.0, y: 8.0, },
      padding: { x: 10.0, y: 6.0, },
      min_height: 28.0,
      font: { size: 13.0, family: @paint.Family::Sans, },
      heading_scale: 1.45,
      caption_scale: 0.82,
      text: l.ink,
      weak_text: l.muted,
      background: l.bg,
      surface: l.inset,
      hovered: @paint.Color::rgb(36, 44, 43),
      active: @paint.Color::rgb(48, 58, 56),
      accent: l.accent,
      outline: @paint.Stroke::new(1.0, l.rule),
      corner: 2.0,
    }
  } else {
    {
      spacing: { x: 10.0, y: 8.0, },
      padding: { x: 10.0, y: 6.0, },
      min_height: 28.0,
      font: { size: 13.0, family: @paint.Family::Sans, },
      heading_scale: 1.45,
      caption_scale: 0.82,
      text: l.ink,
      weak_text: l.muted,
      background: l.bg,
      surface: l.inset,
      hovered: @paint.Color::rgb(226, 220, 205),
      active: @paint.Color::rgb(214, 207, 190),
      accent: l.accent,
      outline: @paint.Stroke::new(1.0, l.rule),
      corner: 2.0,
    }
  }
}

///|
pub fn mono(size : Double) -> @paint.FontId {
  { size, family: @paint.Family::Mono, }
}

///|
pub fn sans(size : Double) -> @paint.FontId {
  { size, family: @paint.Family::Sans, }
}

///|
pub fn serif(size : Double) -> @paint.FontId {
  { size, family: @paint.Family::Serif, }
}

///|
pub fn fade(c : @paint.Color, alpha : Double) -> @paint.Color {
  let a = (c.a.to_double() * @emath.clamp(alpha, 0.0, 1.0) + 0.5).to_int()
  { ..c, a, }
}

///|
pub fn with_alpha(c : @paint.Color, a : Int32) -> @paint.Color {
  { ..c, a, }
}

///|
pub fn rect_of(x : Double, y : Double, w : Double, h : Double) -> @emath.Rect {
  @emath.Rect::of({ x, y, }, { x: x + w, y: y + h, })
}

///|
pub fn galley_of(
  ui : @ctx.Ui,
  text : String,
  font : @paint.FontId,
) -> @paint.Galley {
  @text.line(ui.ctx().backend(), text, font)
}

///|
pub fn text_width(ui : @ctx.Ui, text : String, font : @paint.FontId) -> Double {
  @text.line(ui.ctx().backend(), text, font).size.x
}

///|
pub fn draw_text(
  ui : @ctx.Ui,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
) -> Double {
  let g = @text.line(ui.ctx().backend(), text, font)
  ui.painter().galley({ x, y, }, g, color)
  g.size.x
}

///|
/// Draw text clipped to a rectangle, used for tickers and paper strips.
pub fn draw_text_in(
  ui : @ctx.Ui,
  x : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
  clip : @emath.Rect,
) -> Unit {
  let g = @text.line(ui.ctx().backend(), text, font)
  ui.painter().sub(clip).galley({ x, y, }, g, color)
}

///|
pub fn draw_text_right(
  ui : @ctx.Ui,
  right : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
) -> Unit {
  let w = text_width(ui, text, font)
  draw_text(ui, right - w, y, text, font, color) |> ignore
}

///|
pub fn draw_text_center(
  ui : @ctx.Ui,
  cx : Double,
  y : Double,
  text : String,
  font : @paint.FontId,
  color : @paint.Color,
) -> Unit {
  let w = text_width(ui, text, font)
  draw_text(ui, cx - w / 2.0, y, text, font, color) |> ignore
}

///|
/// Points along a circular arc, so gauges can be drawn with the library's
/// straight-segment paths.
pub fn arc_points(
  cx : Double,
  cy : Double,
  r : Double,
  a0 : Double,
  a1 : Double,
  steps : Int32,
) -> Array[@emath.Vec2] {
  let pts : Array[@emath.Vec2] = []
  let n = if steps < 1 { 1 } else { steps }
  for i in 0..<=n {
    let t = i.to_double() / n.to_double()
    let a = a0 + (a1 - a0) * t
    pts.push({ x: cx + @math.cos(a) * r, y: cy + @math.sin(a) * r, })
  }
  pts
}

///|
/// A rounded-cap arc stroke.
pub fn arc_stroke(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  a0 : Double,
  a1 : Double,
  width : Double,
  color : @paint.Color,
) -> Unit {
  let span = a1 - a0
  let wide = span > 1.2 || span < -1.2
  let steps = if wide { 28 } else { 16 }
  ui
  .painter()
  .path(
    arc_points(cx, cy, r, a0, a1, steps),
    stroke=@paint.Stroke::new(width, color),
  )
}

///|
/// The instrument plate used for every panel on the canvas: a hard offset
/// shadow, a hairline body, a header strip with an index number, and small
/// registration ticks at the corners.
pub fn draw_panel(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  look : Look,
  index : String,
  title : String,
  meta : String,
) -> @emath.Rect {
  let p = ui.painter()
  let header = 26.0
  p.rect(rect.translate({ x: 4.0, y: 4.0, }), fill=look.shadow)
  p.rect(
    rect,
    fill=look.panel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let head = rect_of(
    rect.min.x + 1.0,
    rect.min.y + 1.0,
    rect.width() - 2.0,
    header - 1.0,
  )
  p.rect(
    head,
    fill=if look.dark {
      @paint.Color::rgb(29, 35, 35)
    } else {
      @paint.Color::rgb(241, 236, 224)
    },
  )
  p.line(
    { x: rect.min.x, y: rect.min.y + header, },
    { x: rect.max.x, y: rect.min.y + header, },
    @paint.Stroke::new(1.0, look.rule),
  )
  p.rect(
    rect_of(rect.min.x + 1.0, rect.min.y + 1.0, 34.0, header - 1.0),
    fill=look.accent,
  )
  draw_text_center(
    ui,
    rect.min.x + 18.0,
    rect.min.y + 7.0,
    index,
    mono(10.0),
    look.bg,
  )
  draw_text(
    ui,
    rect.min.x + 44.0,
    rect.min.y + 7.0,
    title,
    mono(11.0),
    look.ink,
  )
  |> ignore
  if meta != "" {
    draw_text_right(
      ui,
      rect.max.x - 10.0,
      rect.min.y + 7.0,
      meta,
      mono(10.0),
      look.muted,
    )
  }
  // registration ticks
  let tick = 6.0
  let stroke = @paint.Stroke::new(1.0, look.rule)
  p.line(
    { x: rect.max.x - 10.0, y: rect.max.y - 10.0, },
    { x: rect.max.x - 10.0 + tick, y: rect.max.y - 10.0, },
    stroke,
  )
  p.line(
    { x: rect.max.x - 10.0, y: rect.max.y - 10.0, },
    { x: rect.max.x - 10.0, y: rect.max.y - 10.0 + tick, },
    stroke,
  )
  rect_of(
    rect.min.x + 16.0,
    rect.min.y + header + 12.0,
    rect.width() - 32.0,
    rect.height() - header - 24.0,
  )
}

///|
/// A pressed-in key or button body with a visible bevel and an optional state.
pub fn draw_key(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  look : Look,
  label : String,
  active : Bool,
  hot : Bool,
) -> Unit {
  let p = ui.painter()
  let offset = if active { 1.0 } else { 0.0 }
  let body = rect.translate({ x: 0.0, y: offset, })
  if !active {
    p.rect(rect.translate({ x: 0.0, y: 2.0, }), fill=look.shadow)
  }
  p.rect(
    body,
    fill=if active {
      look.accent
    } else if hot {
      if look.dark {
        @paint.Color::rgb(46, 56, 54)
      } else {
        @paint.Color::rgb(228, 221, 204)
      }
    } else {
      look.inset
    },
    stroke=@paint.Stroke::new(
      1.0,
      if active || hot {
        look.accent
      } else {
        look.rule
      },
    ),
    corner=@paint.Corner::same(2.0),
  )
  if !active {
    p.line(
      { x: body.min.x + 3.0, y: body.min.y + 2.0, },
      { x: body.max.x - 3.0, y: body.min.y + 2.0, },
      @paint.Stroke::new(
        1.0,
        fade(
          if look.dark {
            look.ink
          } else {
            @paint.Color::rgb(255, 255, 255)
          },
          if look.dark {
            0.12
          } else {
            0.6
          },
        ),
      ),
    )
  }
  let font = mono(10.0)
  let w = text_width(ui, label, font)
  draw_text(
    ui,
    body.min.x + (body.width() - w) / 2.0,
    body.min.y + (body.height() - 13.0) / 2.0,
    label,
    font,
    if active {
      look.bg
    } else {
      look.ink
    },
  )
  |> ignore
}

///|
/// Deterministic dotted grid background on the canvas.
pub fn draw_grid(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  step : Double,
  color : @paint.Color,
) -> Unit {
  let p = ui.painter().sub(rect)
  let stroke = @paint.Stroke::new(1.0, color)
  let mut x = rect.min.x + step
  while x < rect.max.x {
    let x0 : @emath.Vec2 = { x, y: rect.min.y, }
    let x1 : @emath.Vec2 = { x, y: rect.max.y, }
    p.line(x0, x1, stroke)
    x += step
  }
  let mut y = rect.min.y + step
  while y < rect.max.y {
    let y0 : @emath.Vec2 = { x: rect.min.x, y, }
    let y1 : @emath.Vec2 = { x: rect.max.x, y, }
    p.line(y0, y1, stroke)
    y += step
  }
}

///|
/// Two decimal places without pulling in a formatter for a few readouts.
pub fn fmt2(v : Double) -> String {
  let rounded = (v * 100.0 + 0.5).to_int()
  let sign = if rounded < 0 { "-" } else { "" }
  let mag = if rounded < 0 { -rounded } else { rounded }
  let whole = mag / 100
  let frac = mag % 100
  let f = if frac < 10 { "0" + frac.to_string() } else { frac.to_string() }
  sign + whole.to_string() + "." + f
}

///|
/// Clamp to an integer display.
pub fn fmt_int(v : Double) -> String {
  let rounded = (v + 0.5).to_int()
  rounded.to_string()
}

///|
/// One key on the typewriter or footer, labelled and hit-tested by salt.
pub fn hit_rect(
  ui : @ctx.Ui,
  rect : @emath.Rect,
  salt : String,
  sense : @hit.Sense,
) -> @hit.Response {
  ui.ctx().interact(ui.next_id(salt), rect, sense, enabled=ui.is_enabled())
}
