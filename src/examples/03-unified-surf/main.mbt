// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn main {
  let keymap = @ui.KeyMap::new().bind(
    @ui.Shortcut::new(
      @spec.Key::Char('s'),
      mods=@spec.Modifiers::new(ctrl=true),
    ),
    10,
  )
  let runtime = @ui.Runtime::new(
    0,
    fn(model, msg : Int32) { model + msg },
    fn(model) {
      @ui.col("root", [
        @ui.heading("hdr", "Unified Surf Count: \{model}"),
        @ui.row("actions", [
          @ui.button("inc", "Add").on_click_msg(1),
          @ui.badge("status", if model > 0 { "dirty" } else { "clean" }),
        ]),
        @ui.slot3d("scene", scene_tag="preview"),
      ])
    },
    engine=@surf.EguiEngine::new(),
    keymap~,
    theme=@ui.Theme::default(
      mode=@spec.ThemeMode::Scheduled(light_hour=7, dark_hour=19),
    ),
  )
  runtime.set_clock_hour(21)
  let vp = @spec.Viewport::new(480.0, 320.0, cols=60, rows=20)
  let frame = @spec.App::step(
    runtime,
    @spec.RawInput::new(vp, events=[
      @spec.Event::KeyDown(
        key=@spec.Key::Char('s'),
        mods=@spec.Modifiers::new(ctrl=true),
        repeat=false,
      ),
    ]),
  )
  let svg = @svg.render(frame)
  let rec = @record.snapshot(frame)
  if @env.args().contains("--svg") {
    println(svg)
  } else {
    println(
      "count=\{runtime.model()} svg=\{svg.length()} rec=\{rec.length()} passes3d=\{frame.passes_3d.length()}",
    )
  }
}
