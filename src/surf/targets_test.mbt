// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "step_for_target emits Frame for desktop, browser, and headless with Pass3D" {
  let app = @surf.EguiApp::new(
    fn(ui) { @widget.button(ui, "L5 multi-target") |> ignore },
    title=Some("demo"),
  )
  let vp = @spec.Viewport::new(800.0, 600.0)
  let raw = @spec.RawInput::new(vp)
  let p3d = @spec.Pass3D::new(
    "scene",
    @moonmath.Rect::new(
      @moonmath.Vec2::zero(),
      @moonmath.Vec2::new(400.0F, 300.0F),
    ),
  )

  let gpu_frame = @surf.step_for_target(
    app,
    raw,
    @surf.TargetProfile::DesktopGpu,
    passes_3d=[p3d],
  )
  assert_eq(gpu_frame.passes_3d.length(), 1)
  assert_true(@surf.TargetProfile::DesktopGpu.is_native_desktop())

  let html_frame = @surf.step_for_target(
    app,
    raw,
    @surf.TargetProfile::WebHtml,
    passes_3d=[p3d],
  )
  assert_eq(html_frame.passes_3d.length(), 0)
  assert_true(@surf.TargetProfile::WebHtml.is_browser())

  let headless_frame = @surf.step_for_target(
    app,
    raw,
    @surf.TargetProfile::Headless,
    passes_3d=[p3d],
  )
  assert_eq(headless_frame.passes_3d.length(), 1)
}
