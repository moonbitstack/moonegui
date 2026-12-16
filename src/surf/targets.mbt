// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// First-class output host profile for `moonegui`.
#derive(Eq, @debug.Debug)
pub(all) enum TargetProfile {
  WebHtml
  WebCanvas
  DesktopSoft
  DesktopGpu
  Headless
}

///|
pub fn TargetProfile::is_native_desktop(self : TargetProfile) -> Bool {
  match self {
    DesktopSoft | DesktopGpu => true
    _ => false
  }
}

///|
pub fn TargetProfile::is_browser(self : TargetProfile) -> Bool {
  match self {
    WebHtml | WebCanvas => true
    _ => false
  }
}

///|
pub fn TargetProfile::supports_3d_pass(self : TargetProfile) -> Bool {
  match self {
    WebCanvas | DesktopGpu | Headless => true
    _ => false
  }
}

///|
/// Step an `EguiApp` targeting `profile`, attaching any `passes_3d` (e.g. `moon3d`)
/// when the host profile supports 3D viewports.
pub fn step_for_target(
  app : EguiApp,
  raw : @spec.RawInput,
  profile : TargetProfile,
  passes_3d~ : Array[@spec.Pass3D] = [],
) -> @spec.Frame {
  let egui_raw = from_moonsurf_input(raw)
  let out = app.ctx.run(egui_raw, app.draw)
  let attached_3d = if profile.supports_3d_pass() { passes_3d } else { [] }
  output_to_frame(
    out,
    raw.viewport,
    background=color_to_rgba(app.ctx.style().background),
    title?=app.title,
    passes_3d=attached_3d,
  )
}
