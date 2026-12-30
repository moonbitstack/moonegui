// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Pixel-layout engine bridging `moonsurf/ui` `RenderNode` trees to `moonegui` widgets and `DrawCmd`s.
pub struct EguiEngine {
  ctx : @ctx.Ctx
}

///|
/// Create a pixel layout engine backed by a `moonegui` backend (defaults to `@back.Rec::new()`).
pub fn EguiEngine::new(back~ : &@back.Backend = @back.Rec::new()) -> EguiEngine {
  { ctx: @ctx.Ctx::new(back, style=@ctx.dark), }
}

///|
/// Immediate-mode `moonegui` application implementing `@spec.App`.
pub struct EguiApp {
  ctx : @ctx.Ctx
  title : String?
  draw : (@ctx.Ui) -> Unit
}

///|
/// Wrap a `moonegui` immediate-mode draw closure as a `moonsurf` `App`.
pub fn EguiApp::new(
  draw : (@ctx.Ui) -> Unit,
  back~ : &@back.Backend = @back.Rec::new(),
  style~ : @ctx.Style = @ctx.dark,
  title? : String,
) -> EguiApp {
  { ctx: @ctx.Ctx::new(back, style~), title, draw, }
}

///|
pub impl @spec.App for EguiApp with fn step(self, raw) {
  let egui_raw = from_moonsurf_input(raw)
  let out = self.ctx.run(egui_raw, self.draw)
  output_to_frame(
    out,
    raw.viewport,
    background=color_to_rgba(self.ctx.style().background),
    title?=self.title,
  )
}

///|
pub impl @ui.LayoutEngine for EguiEngine with fn render(
  self,
  root,
  vp,
  pal,
  focused,
  hovered,
) {
  let style = style_from_palette(pal)
  if style != self.ctx.style() {
    self.ctx.set_style(style)
  }
  let raw : @input.Raw = {
    screen: { min: { x: 0.0, y: 0.0, }, max: { x: vp.width, y: vp.height, }, },
    events: [],
    time: 0.0,
    dt: 0.0,
    focused: true,
  }
  let boxes : Array[@ui.HitBox] = []
  let passes_3d : Array[@spec.Pass3D] = []
  let extra_draw : Array[@spec.DrawCmd] = []
  let mut root_sem : @spec.SemanticNode? = None
  let out = self.ctx.run(raw, fn(ui) {
    root_sem = Some(
      render_widget_and_sem(
        ui, root, pal, focused, hovered, boxes, passes_3d, extra_draw,
      ),
    )
  })
  let sem = match root_sem {
    Some(s) => [s]
    None => []
  }
  let frame = output_to_frame(
    out,
    vp,
    background=pal.bg,
    semantic=sem,
    passes_3d~,
  )
  for cmd in extra_draw {
    frame.draw.push(cmd)
  }
  (frame, boxes)
}
