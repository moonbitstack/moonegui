// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The browser canvas host. Every function here is plumbing between the
/// compiled engine and a 2D canvas: measure text, rasterise the draw commands
/// of a `moonsurf.Frame`, and keep the backing store in step with the element.
///
/// Numbers and strings cross the boundary; no engine state lives in the page.
extern "js" fn js_attach(canvas_id : String) -> Int32 =
  #| (canvasId) => {
  #|   const m = globalThis.__mng || (globalThis.__mng = { canvases: new Map(), meter: document.createElement("canvas").getContext("2d") });
  #|   const el = document.getElementById(canvasId);
  #|   if (!el) return 0;
  #|   const s = { el, ctx: el.getContext("2d"), w: 1, h: 1, dpr: 1 };
  #|   m.canvases.set(canvasId, s);
  #|   return 1;
  #| }

///|
extern "js" fn js_sync(canvas_id : String) -> Unit =
  #| (canvasId) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   if (!s) return;
  #|   const box = s.el.getBoundingClientRect();
  #|   const w = Math.max(1, Math.round(box.width));
  #|   const h = Math.max(1, Math.round(box.height));
  #|   const dpr = globalThis.devicePixelRatio || 1;
  #|   s.w = w; s.h = h; s.dpr = dpr;
  #|   const bw = Math.max(1, Math.round(w * dpr));
  #|   const bh = Math.max(1, Math.round(h * dpr));
  #|   if (s.el.width !== bw) s.el.width = bw;
  #|   if (s.el.height !== bh) s.el.height = bh;
  #| }

///|
extern "js" fn js_width(canvas_id : String) -> Double =
  #| (canvasId) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   return s ? s.w : 1;
  #| }

///|
extern "js" fn js_height(canvas_id : String) -> Double =
  #| (canvasId) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   return s ? s.h : 1;
  #| }

///|
extern "js" fn js_dpr(canvas_id : String) -> Double =
  #| (canvasId) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   return s ? s.dpr : 1;
  #| }

///|
extern "js" fn js_measure(text : String, size : Double, mode : Int32) -> Double =
  #| (text, size, mode) => {
  #|   const m = globalThis.__mng;
  #|   const c = m.meter;
  #|   const family = mode === 1
  #|     ? '"IBM Plex Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace'
  #|     : mode === 2
  #|       ? '"Instrument Serif", Georgia, "Times New Roman", serif'
  #|       : '"IBM Plex Sans", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
  #|   c.font = (mode === 1 ? "500 " : "400 ") + size + "px " + family;
  #|   return c.measureText(text).width;
  #| }

///|
extern "js" fn js_line_height(size : Double) -> Double =
  #| (size) => Math.round(size * 1.35)

///|
extern "js" fn js_prefix(
  text : String,
  size : Double,
  mode : Int32,
  room : Double,
) -> Int32 =
  #| (text, size, mode, room) => {
  #|   if (room <= 0) return 0;
  #|   const m = globalThis.__mng;
  #|   const c = m.meter;
  #|   const family = mode === 1
  #|     ? '"IBM Plex Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace'
  #|     : mode === 2
  #|       ? '"Instrument Serif", Georgia, "Times New Roman", serif'
  #|       : '"IBM Plex Sans", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
  #|   c.font = (mode === 1 ? "500 " : "400 ") + size + "px " + family;
  #|   if (c.measureText(text).width <= room) return text.length;
  #|   let low = 0, high = text.length;
  #|   while (low < high) {
  #|     let mid = (low + high + 1) >> 1;
  #|     const code = text.charCodeAt(mid);
  #|     if (code >= 0xDC00 && code <= 0xDFFF) mid -= 1;
  #|     if (mid <= low) break;
  #|     if (c.measureText(text.slice(0, mid)).width <= room) low = mid;
  #|     else high = mid - 1;
  #|   }
  #|   return low;
  #| }

///|
extern "js" fn js_clear(canvas_id : String) -> Unit =
  #| (canvasId) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   if (!s) return;
  #|   const c = s.ctx;
  #|   c.setTransform(s.dpr, 0, 0, s.dpr, 0, 0);
  #|   c.clearRect(0, 0, s.w, s.h);
  #| }

///|
extern "js" fn js_begin(
  canvas_id : String,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (canvasId, r, g, b, a) => {
  #|   const s = globalThis.__mng.canvases.get(canvasId);
  #|   if (!s) return;
  #|   const c = s.ctx;
  #|   c.setTransform(s.dpr, 0, 0, s.dpr, 0, 0);
  #|   c.globalAlpha = 1;
  #|   c.fillStyle = "rgba(" + r + "," + g + "," + b + "," + (a / 255) + ")";
  #|   c.fillRect(0, 0, s.w, s.h);
  #| }

///|
extern "js" fn js_push_clip(
  canvas_id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit =
  #| (canvasId, x, y, w, h) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   c.save();
  #|   c.beginPath();
  #|   c.rect(x, y, w, h);
  #|   c.clip();
  #| }

///|
extern "js" fn js_pop_clip(canvas_id : String) -> Unit =
  #| (canvasId) => globalThis.__mng.canvases.get(canvasId).ctx.restore()

///|
extern "js" fn js_rect(
  canvas_id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
  radius : Double,
  fr : Int32,
  fg : Int32,
  fb : Int32,
  fa : Int32,
  has_fill : Int32,
  sr : Int32,
  sg : Int32,
  sb : Int32,
  sa : Int32,
  sw : Double,
  has_stroke : Int32,
) -> Unit =
  #| (canvasId, x, y, w, h, radius, fr, fg, fb, fa, hasFill, sr, sg, sb, sa, sw, hasStroke) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   const shape = (rx, ry, rw, rh, rr) => {
  #|     c.beginPath();
  #|     const r = Math.max(0, Math.min(rr, rw / 2, rh / 2));
  #|     if (r > 0 && c.roundRect) c.roundRect(rx, ry, rw, rh, r);
  #|     else c.rect(rx, ry, rw, rh);
  #|   };
  #|   if (hasFill) {
  #|     c.fillStyle = "rgba(" + fr + "," + fg + "," + fb + "," + (fa / 255) + ")";
  #|     shape(x, y, w, h, radius);
  #|     c.fill();
  #|   }
  #|   if (hasStroke) {
  #|     c.strokeStyle = "rgba(" + sr + "," + sg + "," + sb + "," + (sa / 255) + ")";
  #|     c.lineWidth = sw;
  #|     const half = sw / 2;
  #|     shape(x + half, y + half, Math.max(0, w - sw), Math.max(0, h - sw), Math.max(0, radius - half));
  #|     c.stroke();
  #|   }
  #| }

///|
extern "js" fn js_circle(
  canvas_id : String,
  cx : Double,
  cy : Double,
  radius : Double,
  fr : Int32,
  fg : Int32,
  fb : Int32,
  fa : Int32,
  has_fill : Int32,
  sr : Int32,
  sg : Int32,
  sb : Int32,
  sa : Int32,
  sw : Double,
  has_stroke : Int32,
) -> Unit =
  #| (canvasId, cx, cy, radius, fr, fg, fb, fa, hasFill, sr, sg, sb, sa, sw, hasStroke) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   c.beginPath();
  #|   c.arc(cx, cy, Math.max(0, radius), 0, Math.PI * 2);
  #|   if (hasFill) {
  #|     c.fillStyle = "rgba(" + fr + "," + fg + "," + fb + "," + (fa / 255) + ")";
  #|     c.fill();
  #|   }
  #|   if (hasStroke) {
  #|     c.strokeStyle = "rgba(" + sr + "," + sg + "," + sb + "," + (sa / 255) + ")";
  #|     c.lineWidth = sw;
  #|     c.stroke();
  #|   }
  #| }

///|
extern "js" fn js_path_begin(canvas_id : String) -> Unit =
  #| (canvasId) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   c.beginPath();
  #| }

///|
extern "js" fn js_path_move(canvas_id : String, x : Double, y : Double) -> Unit =
  #| (canvasId, x, y) => globalThis.__mng.canvases.get(canvasId).ctx.moveTo(x, y)

///|
extern "js" fn js_path_line(canvas_id : String, x : Double, y : Double) -> Unit =
  #| (canvasId, x, y) => globalThis.__mng.canvases.get(canvasId).ctx.lineTo(x, y)

///|
extern "js" fn js_path_quad(
  canvas_id : String,
  cx : Double,
  cy : Double,
  x : Double,
  y : Double,
) -> Unit =
  #| (canvasId, cx, cy, x, y) => globalThis.__mng.canvases.get(canvasId).ctx.quadraticCurveTo(cx, cy, x, y)

///|
extern "js" fn js_path_cubic(
  canvas_id : String,
  c1x : Double,
  c1y : Double,
  c2x : Double,
  c2y : Double,
  x : Double,
  y : Double,
) -> Unit =
  #| (canvasId, c1x, c1y, c2x, c2y, x, y) => globalThis.__mng.canvases.get(canvasId).ctx.bezierCurveTo(c1x, c1y, c2x, c2y, x, y)

///|
extern "js" fn js_path_close(canvas_id : String) -> Unit =
  #| (canvasId) => globalThis.__mng.canvases.get(canvasId).ctx.closePath()

///|
extern "js" fn js_path_fill(
  canvas_id : String,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (canvasId, r, g, b, a) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   c.fillStyle = "rgba(" + r + "," + g + "," + b + "," + (a / 255) + ")";
  #|   c.fill();
  #| }

///|
extern "js" fn js_path_stroke(
  canvas_id : String,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
  width : Double,
) -> Unit =
  #| (canvasId, r, g, b, a, width) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   c.strokeStyle = "rgba(" + r + "," + g + "," + b + "," + (a / 255) + ")";
  #|   c.lineWidth = width;
  #|   c.lineJoin = "round";
  #|   c.lineCap = "round";
  #|   c.stroke();
  #| }

///|
extern "js" fn js_text(
  canvas_id : String,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  mode : Int32,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (canvasId, x, y, text, size, mode, r, g, b, a) => {
  #|   const c = globalThis.__mng.canvases.get(canvasId).ctx;
  #|   const family = mode === 1
  #|     ? '"IBM Plex Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace'
  #|     : mode === 2
  #|       ? '"Instrument Serif", Georgia, "Times New Roman", serif'
  #|       : '"IBM Plex Sans", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
  #|   c.font = (mode === 1 ? "500 " : "400 ") + size + "px " + family;
  #|   c.textBaseline = "top";
  #|   c.textAlign = "left";
  #|   c.fillStyle = "rgba(" + r + "," + g + "," + b + "," + (a / 255) + ")";
  #|   c.fillText(text, x, y);
  #| }

///|
/// The text metrics backend used by the engine on the page. Only three
/// measuring functions matter: the frame is painted from its `DrawCmd`s, not
/// through the backend's draw methods.
pub struct Meter {
  unit : Int32
}

///|
pub fn Meter::new() -> Meter {
  { unit: 0, }
}

///|
fn family_mode(font : @paint.FontId) -> Int32 {
  match font.family {
    @paint.Family::Mono => 1
    @paint.Family::Serif => 2
    _ => 0
  }
}

///|
pub impl @back.Backend for Meter with fn measure(_self, text, font) {
  {
    x: js_measure(text, font.size, family_mode(font)),
    y: js_line_height(font.size),
  }
}

///|
pub impl @back.Backend for Meter with fn line_height(_self, font) {
  js_line_height(font.size)
}

///|
pub impl @back.Backend for Meter with fn measure_prefix(
  _self,
  text,
  font,
  width,
) {
  js_prefix(text, font.size, family_mode(font), width)
}

///|
pub impl @back.Backend for Meter with fn push_clip(_self, _rect) {
  ()
}

///|
pub impl @back.Backend for Meter with fn pop_clip(_self) {
  ()
}

///|
pub impl @back.Backend for Meter with fn fill_rect(_self, _rect, _corner, _c) {
  ()
}

///|
pub impl @back.Backend for Meter with fn stroke_rect(
  _self,
  _rect,
  _corner,
  _stroke,
) {
  ()
}

///|
pub impl @back.Backend for Meter with fn fill_circle(
  _self,
  _centre,
  _radius,
  _c,
) {
  ()
}

///|
pub impl @back.Backend for Meter with fn stroke_circle(
  _self,
  _centre,
  _radius,
  _stroke,
) {
  ()
}

///|
pub impl @back.Backend for Meter with fn stroke_path(
  _self,
  _points,
  _closed,
  _stroke,
) {
  ()
}

///|
pub impl @back.Backend for Meter with fn fill_path(_self, _points, _c) {
  ()
}

///|
pub impl @back.Backend for Meter with fn fill_text(_self, _at, _text, _font, _c) {
  ()
}

///|
fn paint_fill(fill : @spec.Fill) -> (@paint.Color, Bool) {
  match fill {
    @spec.Solid(c) => (@surf.rgba_to_color(c), true)
    @spec.LinearGradient(stops~, ..) | @spec.RadialGradient(stops~, ..) =>
      if stops.length() > 0 {
        (@surf.rgba_to_color(stops[0].color), true)
      } else {
        (@paint.clear, false)
      }
  }
}

///|
fn math_x(rect : @moonmath.Rect) -> Double {
  rect.origin.x.to_double()
}

///|
fn math_y(rect : @moonmath.Rect) -> Double {
  rect.origin.y.to_double()
}

///|
fn math_w(rect : @moonmath.Rect) -> Double {
  rect.size.x.to_double()
}

///|
fn math_h(rect : @moonmath.Rect) -> Double {
  rect.size.y.to_double()
}

///|
fn paint_rect(canvas_id : String, rect : @moonmath.Rect) -> Unit {
  js_push_clip(
    canvas_id,
    math_x(rect),
    math_y(rect),
    math_w(rect),
    math_h(rect),
  )
}

///|
/// Rasterise one `moonsurf.Frame` on the canvas. This is the whole host-side
/// renderer: it understands the frame's draw commands and nothing about
/// layouts, widgets or state.
pub fn present_frame(canvas_id : String, frame : @spec.Frame) -> Unit {
  let bg = @surf.rgba_to_color(frame.background)
  if bg.a == 0 {
    js_clear(canvas_id)
  } else {
    js_begin(canvas_id, bg.r, bg.g, bg.b, bg.a)
  }
  for cmd in frame.draw {
    match cmd {
      @spec.DrawCmd::PushClip(rect) => paint_rect(canvas_id, rect)
      @spec.DrawCmd::PopClip => js_pop_clip(canvas_id)
      @spec.DrawCmd::Rect(rect~, radius~, fill~, stroke~) => {
        match fill {
          Some(f) => {
            let (c, ok) = paint_fill(f)
            if ok {
              js_rect(
                canvas_id,
                math_x(rect),
                math_y(rect),
                math_w(rect),
                math_h(rect),
                radius,
                c.r,
                c.g,
                c.b,
                c.a,
                1,
                0,
                0,
                0,
                0,
                0.0,
                0,
              )
            }
          }
          None => ()
        }
        match stroke {
          Some(s) => {
            let c = @surf.rgba_to_color(s.color)
            js_rect(
              canvas_id,
              math_x(rect),
              math_y(rect),
              math_w(rect),
              math_h(rect),
              radius,
              0,
              0,
              0,
              0,
              0,
              c.r,
              c.g,
              c.b,
              c.a,
              s.width,
              1,
            )
          }
          None => ()
        }
      }
      @spec.DrawCmd::Circle(cx~, cy~, r~, fill~, stroke~) => {
        match fill {
          Some(f) => {
            let (c, ok) = paint_fill(f)
            if ok {
              js_circle(
                canvas_id,
                cx,
                cy,
                r,
                c.r,
                c.g,
                c.b,
                c.a,
                1,
                0,
                0,
                0,
                0,
                0.0,
                0,
              )
            }
          }
          None => ()
        }
        match stroke {
          Some(s) => {
            let c = @surf.rgba_to_color(s.color)
            js_circle(
              canvas_id,
              cx,
              cy,
              r,
              0,
              0,
              0,
              0,
              0,
              c.r,
              c.g,
              c.b,
              c.a,
              s.width,
              1,
            )
          }
          None => ()
        }
      }
      @spec.DrawCmd::Path(ops~, fill~, stroke~) => {
        js_path_begin(canvas_id)
        for op in ops {
          match op {
            @spec.PathOp::MoveTo(x, y) => js_path_move(canvas_id, x, y)
            @spec.PathOp::LineTo(x, y) => js_path_line(canvas_id, x, y)
            @spec.PathOp::QuadTo(cx, cy, x, y) =>
              js_path_quad(canvas_id, cx, cy, x, y)
            @spec.PathOp::CubicTo(c1x, c1y, c2x, c2y, x, y) =>
              js_path_cubic(canvas_id, c1x, c1y, c2x, c2y, x, y)
            @spec.PathOp::Close => js_path_close(canvas_id)
          }
        }
        match fill {
          Some(f) => {
            let (c, ok) = paint_fill(f)
            if ok {
              js_path_fill(canvas_id, c.r, c.g, c.b, c.a)
            }
          }
          None => ()
        }
        match stroke {
          Some(s) => {
            let c = @surf.rgba_to_color(s.color)
            js_path_stroke(canvas_id, c.r, c.g, c.b, c.a, s.width)
          }
          None => ()
        }
      }
      @spec.DrawCmd::TextRun(x~, y~, text~, size~, font~, color~, ..) => {
        let c = @surf.rgba_to_color(color)
        let mode = if font.contains("mono") || font.contains("Mono") {
          1
        } else if font.contains("serif") || font.contains("Serif") {
          2
        } else {
          0
        }
        js_text(canvas_id, x, y, text, size, mode, c.r, c.g, c.b, c.a)
      }
      _ => ()
    }
  }
}

///|
/// Read the canvas's current logical size and device pixel ratio.
pub fn sync_canvas(canvas_id : String) -> Unit {
  js_sync(canvas_id)
}

///|
pub fn canvas_width(canvas_id : String) -> Double {
  js_width(canvas_id)
}

///|
pub fn canvas_height(canvas_id : String) -> Double {
  js_height(canvas_id)
}

///|
pub fn canvas_dpr(canvas_id : String) -> Double {
  js_dpr(canvas_id)
}

///|
/// Register the canvas element with the host state.
pub fn attach_canvas(canvas_id : String) -> Bool {
  js_attach(canvas_id) != 0
}
