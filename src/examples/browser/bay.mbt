// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Shared state for the multi-device interactive hardware bay (PS2 gamepad
/// console, smartphone, tablet and desktop workstation) plus live hero studio.
pub struct DeviceBayState {
  mut bay_tab : Int32
  mut sync_level : Double
  mut sync_gain : Double
  mut sync_live : Bool
  mut sync_alert : Bool
  mut sync_tab : Int32
  mut sync_note : String
  mut sync_clicks : Int32
  mut last_event : String
  mut hero_tab : Int32
  mut hero_pulse : Double
  mut ps2_up : Bool
  mut ps2_down : Bool
  mut ps2_left : Bool
  mut ps2_right : Bool
  mut ps2_tri : Bool
  mut ps2_cir : Bool
  mut ps2_crs : Bool
  mut ps2_sqr : Bool
  mut ps2_l1 : Bool
  mut ps2_r1 : Bool
  mut ps2_px : Double
  mut ps2_py : Double
  mut ps2_tx : Double
  mut ps2_ty : Double
  mut ps2_score : Int32
  mut ps2_hits : Int32
  mut ps2_chord : String
  mut ps2_flash : Double
  mut ps2_seed : Int32
  ps2_log : Array[String]
  phone_interp : @view.Interp
  tab_interp : @view.Interp
  pc_interp : @view.Interp
  hero_interp : @view.Interp
}

///|
pub fn DeviceBayState::new() -> DeviceBayState {
  {
    bay_tab: 0,
    sync_level: 0.62,
    sync_gain: 0.44,
    sync_live: true,
    sync_alert: false,
    sync_tab: 0,
    sync_note: "SYNCED",
    sync_clicks: 0,
    last_event: "ready",
    hero_tab: 0,
    hero_pulse: 0.0,
    ps2_up: false,
    ps2_down: false,
    ps2_left: false,
    ps2_right: false,
    ps2_tri: false,
    ps2_cir: false,
    ps2_crs: false,
    ps2_sqr: false,
    ps2_l1: false,
    ps2_r1: false,
    ps2_px: 0.5,
    ps2_py: 0.52,
    ps2_tx: 0.72,
    ps2_ty: 0.36,
    ps2_score: 0,
    ps2_hits: 0,
    ps2_chord: "IDLE",
    ps2_flash: 0.0,
    ps2_seed: 17,
    ps2_log: ["BOOT  PS2 + PHONE + TABLET + PC READY"],
    phone_interp: @view.Interp::with_seed("bay-phone"),
    tab_interp: @view.Interp::with_seed("bay-tablet"),
    pc_interp: @view.Interp::with_seed("bay-desktop"),
    hero_interp: @view.Interp::with_seed("hero-mini"),
  }
}

///|
fn bay_push_log(bay : DeviceBayState, line : String) -> Unit {
  bay.ps2_log.push(line)
  if bay.ps2_log.length() > 6 {
    bay.ps2_log.remove(0) |> ignore
  }
  bay.last_event = line
}

///|
fn bay_next_target(bay : DeviceBayState) -> Unit {
  bay.ps2_seed = (bay.ps2_seed * 1103515245 + 12345) & 0x7fff_ffff
  let a = (bay.ps2_seed % 70 + 15).to_double() / 100.0
  bay.ps2_seed = (bay.ps2_seed * 1103515245 + 12345) & 0x7fff_ffff
  let b = (bay.ps2_seed % 64 + 18).to_double() / 100.0
  bay.ps2_tx = a
  bay.ps2_ty = b
}

///|
fn bay_update_chord(bay : DeviceBayState) -> Unit {
  let parts : Array[String] = []
  if bay.ps2_l1 {
    parts.push("L1")
  }
  if bay.ps2_r1 {
    parts.push("R1")
  }
  if bay.ps2_up {
    parts.push("UP")
  }
  if bay.ps2_down {
    parts.push("DOWN")
  }
  if bay.ps2_left {
    parts.push("LEFT")
  }
  if bay.ps2_right {
    parts.push("RIGHT")
  }
  if bay.ps2_tri {
    parts.push("TRI")
  }
  if bay.ps2_cir {
    parts.push("CIR")
  }
  if bay.ps2_crs {
    parts.push("CRS")
  }
  if bay.ps2_sqr {
    parts.push("SQR")
  }
  bay.ps2_chord = if parts.length() == 0 { "IDLE" } else { parts.join(" + ") }
}

///|
fn bay_trigger_action(bay : DeviceBayState, btn : String) -> Unit {
  bay.ps2_flash = 1.0
  let dx = bay.ps2_px - bay.ps2_tx
  let dy = bay.ps2_py - bay.ps2_ty
  let dist = (dx * dx + dy * dy).sqrt()
  if dist < 0.16 {
    bay.ps2_score = bay.ps2_score + 100
    bay.ps2_hits = bay.ps2_hits + 1
    bay_next_target(bay)
    bay_push_log(bay, btn + "  HIT +100 -> " + bay.ps2_score.to_string())
  } else {
    bay.ps2_score = bay.ps2_score + 10
    bay_push_log(bay, btn + "  PULSE +10  CHORD=" + bay.ps2_chord)
  }
}

///|
fn bay_apply_key(
  bay : DeviceBayState,
  key : @spec.Key,
  down : Bool,
  repeat : Bool,
) -> Unit {
  let mut changed = false
  match key {
    @spec.Key::Up | @spec.Key::Char('w') | @spec.Key::Char('W') => {
      bay.ps2_up = down
      changed = true
    }
    @spec.Key::Down | @spec.Key::Char('s') | @spec.Key::Char('S') => {
      bay.ps2_down = down
      changed = true
    }
    @spec.Key::Left | @spec.Key::Char('a') | @spec.Key::Char('A') => {
      bay.ps2_left = down
      changed = true
    }
    @spec.Key::Right | @spec.Key::Char('d') | @spec.Key::Char('D') => {
      bay.ps2_right = down
      changed = true
    }
    @spec.Key::Char('i')
    | @spec.Key::Char('I')
    | @spec.Key::Char('u')
    | @spec.Key::Char('U') => {
      bay.ps2_tri = down
      changed = true
      if down && !repeat {
        bay_update_chord(bay)
        bay_trigger_action(bay, "TRI")
      }
    }
    @spec.Key::Char('l')
    | @spec.Key::Char('L')
    | @spec.Key::Char('c')
    | @spec.Key::Char('C') => {
      bay.ps2_cir = down
      changed = true
      if down && !repeat {
        bay_update_chord(bay)
        bay_trigger_action(bay, "CIR")
      }
    }
    @spec.Key::Space
    | @spec.Key::Char('k')
    | @spec.Key::Char('K')
    | @spec.Key::Char('z')
    | @spec.Key::Char('Z') => {
      bay.ps2_crs = down
      changed = true
      if down && !repeat {
        bay_update_chord(bay)
        bay_trigger_action(bay, "CRS")
      }
    }
    @spec.Key::Char('j')
    | @spec.Key::Char('J')
    | @spec.Key::Char('x')
    | @spec.Key::Char('X') => {
      bay.ps2_sqr = down
      changed = true
      if down && !repeat {
        bay_update_chord(bay)
        bay_trigger_action(bay, "SQR")
      }
    }
    @spec.Key::Char('q') | @spec.Key::Char('Q') => {
      bay.ps2_l1 = down
      changed = true
      if down && !repeat {
        bay.sync_level = @emath.clamp(bay.sync_level - 0.08, 0.0, 1.0)
        bay_push_log(bay, "L1  SYNC LEVEL " + fmt2(bay.sync_level))
      }
    }
    @spec.Key::Char('e') | @spec.Key::Char('E') => {
      bay.ps2_r1 = down
      changed = true
      if down && !repeat {
        bay.sync_level = @emath.clamp(bay.sync_level + 0.08, 0.0, 1.0)
        bay_push_log(bay, "R1  SYNC LEVEL " + fmt2(bay.sync_level))
      }
    }
    _ => ()
  }
  if changed {
    bay_update_chord(bay)
  }
}

///|
pub fn DeviceBayState::on_events(
  self : DeviceBayState,
  events : Array[@spec.Event],
  now : Double,
) -> Unit {
  ignore(now)
  for event in events {
    match event {
      @spec.Event::KeyDown(key~, mods~, repeat~) => {
        if mods.ctrl || mods.alt {
          continue
        }
        bay_apply_key(self, key, true, repeat)
      }
      @spec.Event::KeyUp(key~, ..) => bay_apply_key(self, key, false, false)
      @spec.Event::Focus(false) => {
        self.ps2_up = false
        self.ps2_down = false
        self.ps2_left = false
        self.ps2_right = false
        self.ps2_tri = false
        self.ps2_cir = false
        self.ps2_crs = false
        self.ps2_sqr = false
        self.ps2_l1 = false
        self.ps2_r1 = false
        bay_update_chord(self)
      }
      _ => ()
    }
  }
}

///|
pub fn DeviceBayState::advance(
  self : DeviceBayState,
  dt : Double,
  reduced : Bool,
) -> Unit {
  let step = if reduced { 0.0 } else { dt }
  let speed = 0.62 * step
  let mut mx = 0.0
  let mut my = 0.0
  if self.ps2_left {
    mx -= 1.0
  }
  if self.ps2_right {
    mx += 1.0
  }
  if self.ps2_up {
    my -= 1.0
  }
  if self.ps2_down {
    my += 1.0
  }
  if mx != 0.0 || my != 0.0 {
    self.ps2_px = @emath.clamp(self.ps2_px + mx * speed, 0.08, 0.92)
    self.ps2_py = @emath.clamp(self.ps2_py + my * speed, 0.14, 0.88)
    let dx = self.ps2_px - self.ps2_tx
    let dy = self.ps2_py - self.ps2_ty
    if (dx * dx + dy * dy).sqrt() < 0.095 {
      self.ps2_score = self.ps2_score + 100
      self.ps2_hits = self.ps2_hits + 1
      self.ps2_flash = 1.0
      bay_next_target(self)
      bay_push_log(self, "CATCH  +100 -> " + self.ps2_score.to_string())
    }
  }
  if self.ps2_flash > 0.0 {
    self.ps2_flash = @emath.clamp(self.ps2_flash - dt * 3.4, 0.0, 1.0)
  }
  if self.hero_pulse > 0.0 {
    self.hero_pulse = @emath.clamp(self.hero_pulse - dt * 2.5, 0.0, 1.0)
  }
}

///|
fn bay_apply_sync_event(bay : DeviceBayState, event : @view.Event) -> Unit {
  match event {
    @view.Event::Chosen(tag=t, at=v) =>
      if t.value() == 810 {
        bay.sync_tab = v
        bay_push_log(bay, "SYNC  TAB -> " + v.to_string())
      }
    @view.Event::Toggled(tag=t, value=v) =>
      match t.value() {
        801 => {
          bay.sync_live = v
          bay_push_log(bay, "SYNC  LIVE -> " + (if v { "ON" } else { "HOLD" }))
        }
        802 => {
          bay.sync_alert = v
          bay_push_log(
            bay,
            "SYNC  ALERT -> " + (if v { "ARMED" } else { "OFF" }),
          )
        }
        _ => ()
      }
    @view.Event::Moved(tag=t, value=v) =>
      match t.value() {
        803 => {
          bay.sync_level = v
          bay.last_event = "SYNC LEVEL " + fmt2(v)
        }
        804 => {
          bay.sync_gain = v
          bay.last_event = "SYNC GAIN " + fmt2(v)
        }
        _ => ()
      }
    @view.Event::Clicked(t) =>
      match t.value() {
        805 => {
          bay.sync_clicks = bay.sync_clicks + 1
          bay.ps2_flash = 0.8
          bay_push_log(bay, "SYNC  BROADCAST #" + bay.sync_clicks.to_string())
        }
        806 => {
          bay.sync_level = 0.62
          bay.sync_gain = 0.44
          bay.sync_live = true
          bay.sync_alert = false
          bay.sync_tab = 0
          bay_push_log(bay, "SYNC  RESET PRESET")
        }
        _ => ()
      }
    @view.Event::Edited(tag=t, text=v) =>
      if t.value() == 807 {
        bay.sync_note = v
      }
    @view.Event::Opened(..) => ()
  }
}

///|
fn bay_draw_ps2_triangle(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  color : @paint.Color,
) -> Unit {
  let p = ui.painter()
  let s = @paint.Stroke::new(1.5, color)
  let top : @emath.Vec2 = { x: cx, y: cy - r, }
  let bl : @emath.Vec2 = { x: cx - r * 0.9, y: cy + r * 0.68, }
  let br : @emath.Vec2 = { x: cx + r * 0.9, y: cy + r * 0.68, }
  p.line(top, br, s)
  p.line(br, bl, s)
  p.line(bl, top, s)
}

///|
fn bay_draw_ps2_cross(
  ui : @ctx.Ui,
  cx : Double,
  cy : Double,
  r : Double,
  color : @paint.Color,
) -> Unit {
  let p = ui.painter()
  let s = @paint.Stroke::new(1.6, color)
  let d = r * 0.72
  p.line({ x: cx - d, y: cy - d, }, { x: cx + d, y: cy + d, }, s)
  p.line({ x: cx + d, y: cy - d, }, { x: cx - d, y: cy + d, }, s)
}

///|
fn bay_draw_ps2_deck(
  ui : @ctx.Ui,
  bay : DeviceBayState,
  outer : @emath.Rect,
  look : Look,
  zh : Bool,
  focused : Bool,
  now : Double,
  reduced : Bool,
) -> Unit {
  let title = if zh { "PS2 游戏机台" } else { "PS2 CONSOLE DECK" }
  let meta = if focused {
    if zh {
      "键盘已接管 · WASD/方向键/SPACE"
    } else {
      "KEYS LIVE · WASD / ARROWS / SPACE"
    }
  } else if zh {
    "点击台面接管键盘"
  } else {
    "CLICK DECK FOR KEYBOARD"
  }
  let body = draw_panel(ui, outer, look, "PS2", title, meta)
  let p = ui.painter()
  let wide = body.width() >= 560.0
  let gap = 14.0
  let pad_h = if wide { body.height() * 0.56 } else { body.height() * 0.48 }
  let pad_rect = rect_of(
    body.min.x,
    body.min.y,
    if wide {
      body.width() * 0.58
    } else {
      body.width()
    },
    pad_h,
  )
  let mon_rect = if wide {
    rect_of(
      pad_rect.max.x + gap,
      body.min.y,
      body.width() - pad_rect.width() - gap,
      body.height(),
    )
  } else {
    rect_of(
      body.min.x,
      pad_rect.max.y + gap,
      body.width(),
      body.height() - pad_h - gap,
    )
  }
  let log_rect = if wide {
    rect_of(
      body.min.x,
      pad_rect.max.y + 10.0,
      pad_rect.width(),
      body.height() - pad_h - 10.0,
    )
  } else {
    rect_of(0.0, 0.0, 0.0, 0.0)
  }

  // Controller chassis frame (inspired by DualShock matte shell).
  let shell_fill = if look.dark {
    @paint.Color::rgb(26, 30, 34)
  } else {
    @paint.Color::rgb(42, 46, 52)
  }
  let shell_trim = if focused {
    look.accent
  } else {
    @paint.Color::rgb(74, 82, 92)
  }
  let shell_ink = @paint.Color::rgb(228, 224, 214)
  p.rect(
    pad_rect.translate({ x: 0.0, y: 3.0, }),
    fill=look.shadow,
    corner=@paint.Corner::same(16.0),
  )
  p.rect(
    pad_rect,
    fill=shell_fill,
    stroke=@paint.Stroke::new(if focused { 1.6 } else { 1.0 }, shell_trim),
    corner=@paint.Corner::same(16.0),
  )
  // Left & right handle grip recesses.
  let grip_w = @emath.clamp(pad_rect.width() * 0.14, 22.0, 56.0)
  p.rect(
    rect_of(pad_rect.min.x + 8.0, pad_rect.max.y - 26.0, grip_w, 18.0),
    fill=@paint.Color::rgba(0, 0, 0, 52),
    corner=@paint.Corner::same(8.0),
  )
  p.rect(
    rect_of(pad_rect.max.x - grip_w - 8.0, pad_rect.max.y - 26.0, grip_w, 18.0),
    fill=@paint.Color::rgba(0, 0, 0, 52),
    corner=@paint.Corner::same(8.0),
  )

  // L1 / R1 shoulder bumpers.
  let l1_r = rect_of(pad_rect.min.x + 24.0, pad_rect.min.y + 8.0, 52.0, 17.0)
  let r1_r = rect_of(pad_rect.max.x - 76.0, pad_rect.min.y + 8.0, 52.0, 17.0)
  let l1_resp = hit_rect(ui, l1_r, "ps2-l1", @hit.click)
  let r1_resp = hit_rect(ui, r1_r, "ps2-r1", @hit.click)
  let l1_on = bay.ps2_l1 || l1_resp.pressed
  let r1_on = bay.ps2_r1 || r1_resp.pressed
  if l1_resp.clicked {
    bay.sync_level = @emath.clamp(bay.sync_level - 0.08, 0.0, 1.0)
    bay_push_log(bay, "L1  SYNC LEVEL " + fmt2(bay.sync_level))
  }
  if r1_resp.clicked {
    bay.sync_level = @emath.clamp(bay.sync_level + 0.08, 0.0, 1.0)
    bay_push_log(bay, "R1  SYNC LEVEL " + fmt2(bay.sync_level))
  }
  p.rect(
    l1_r,
    fill=if l1_on { look.accent } else { @paint.Color::rgb(58, 64, 72) },
    corner=@paint.Corner::same(4.0),
  )
  p.rect(
    r1_r,
    fill=if r1_on { look.accent } else { @paint.Color::rgb(58, 64, 72) },
    corner=@paint.Corner::same(4.0),
  )
  draw_text_center(
    ui,
    l1_r.centre().x,
    l1_r.min.y + 3.0,
    "L1 [Q]",
    mono(7.5),
    shell_ink,
  )
  draw_text_center(
    ui,
    r1_r.centre().x,
    r1_r.min.y + 3.0,
    "R1 [E]",
    mono(7.5),
    shell_ink,
  )

  // Center badge + analog LED.
  draw_text_center(
    ui,
    pad_rect.centre().x,
    pad_rect.min.y + 12.0,
    "MOONEGUI // DUAL-2",
    mono(8.0),
    fade(shell_ink, 0.65),
  )
  let led_on = focused || bay.ps2_flash > 0.15
  p.circle(
    { x: pad_rect.centre().x, y: pad_rect.centre().y - 12.0, },
    4.0,
    fill=if led_on { look.accent } else { @paint.Color::rgb(82, 42, 34) },
  )
  draw_text_center(
    ui,
    pad_rect.centre().x,
    pad_rect.centre().y - 2.0,
    "ANALOG",
    mono(7.0),
    fade(shell_ink, 0.6),
  )

  // D-Pad cluster (left).
  let dcx = pad_rect.min.x + pad_rect.width() * 0.22
  let dcy = pad_rect.min.y + pad_rect.height() * 0.49
  let arm = @emath.clamp(pad_rect.height() * 0.145, 18.0, 26.0)
  let d_up = rect_of(dcx - arm * 0.5, dcy - arm * 1.45, arm, arm)
  let d_dn = rect_of(dcx - arm * 0.5, dcy + arm * 0.45, arm, arm)
  let d_lt = rect_of(dcx - arm * 1.45, dcy - arm * 0.5, arm, arm)
  let d_rt = rect_of(dcx + arm * 0.45, dcy - arm * 0.5, arm, arm)
  p.rect(
    rect_of(dcx - arm * 0.5, dcy - arm * 0.5, arm, arm),
    fill=@paint.Color::rgb(18, 20, 24),
  )
  let u_resp = hit_rect(ui, d_up, "ps2-up", @hit.click)
  let d_resp = hit_rect(ui, d_dn, "ps2-dn", @hit.click)
  let l_resp = hit_rect(ui, d_lt, "ps2-lt", @hit.click)
  let r_resp = hit_rect(ui, d_rt, "ps2-rt", @hit.click)
  if u_resp.pressed {
    bay.ps2_py = @emath.clamp(bay.ps2_py - 0.025, 0.14, 0.88)
  }
  if d_resp.pressed {
    bay.ps2_py = @emath.clamp(bay.ps2_py + 0.025, 0.14, 0.88)
  }
  if l_resp.pressed {
    bay.ps2_px = @emath.clamp(bay.ps2_px - 0.025, 0.08, 0.92)
  }
  if r_resp.pressed {
    bay.ps2_px = @emath.clamp(bay.ps2_px + 0.025, 0.08, 0.92)
  }
  let u_on = bay.ps2_up || u_resp.pressed
  let d_on = bay.ps2_down || d_resp.pressed
  let l_on = bay.ps2_left || l_resp.pressed
  let r_on = bay.ps2_right || r_resp.pressed
  let d_dirs : Array[(@emath.Rect, Bool, String)] = [
    (d_up, u_on, "W"),
    (d_dn, d_on, "S"),
    (d_lt, l_on, "A"),
    (d_rt, r_on, "D"),
  ]
  for entry in d_dirs {
    p.rect(
      entry.0,
      fill=if entry.1 { look.accent } else { @paint.Color::rgb(20, 23, 27) },
      stroke=@paint.Stroke::new(1.0, @paint.Color::rgb(82, 90, 98)),
      corner=@paint.Corner::same(3.0),
    )
    draw_text_center(
      ui,
      entry.0.centre().x,
      entry.0.centre().y - 5.5,
      entry.2,
      mono(7.5),
      if entry.1 {
        @paint.Color::rgb(18, 20, 22)
      } else {
        shell_ink
      },
    )
  }

  // Face button diamond (right): Triangle (top), Circle (right), Cross (bottom), Square (left).
  let fcx = pad_rect.max.x - pad_rect.width() * 0.22
  let fcy = dcy
  let br = @emath.clamp(pad_rect.height() * 0.088, 10.5, 14.5)
  let off = br * 1.92
  let c_tri = @paint.Color::rgb(78, 206, 178)
  let c_cir = @paint.Color::rgb(245, 108, 96)
  let c_crs = @paint.Color::rgb(112, 168, 248)
  let c_sqr = @paint.Color::rgb(228, 132, 206)

  let tri_r = rect_of(fcx - br, fcy - off - br, br * 2.0, br * 2.0)
  let cir_r = rect_of(fcx + off - br, fcy - br, br * 2.0, br * 2.0)
  let crs_r = rect_of(fcx - br, fcy + off - br, br * 2.0, br * 2.0)
  let sqr_r = rect_of(fcx - off - br, fcy - br, br * 2.0, br * 2.0)

  let tri_resp = hit_rect(ui, tri_r, "ps2-tri", @hit.click)
  let cir_resp = hit_rect(ui, cir_r, "ps2-cir", @hit.click)
  let crs_resp = hit_rect(ui, crs_r, "ps2-crs", @hit.click)
  let sqr_resp = hit_rect(ui, sqr_r, "ps2-sqr", @hit.click)
  if tri_resp.clicked {
    bay_trigger_action(bay, "TRI")
  }
  if cir_resp.clicked {
    bay_trigger_action(bay, "CIR")
  }
  if crs_resp.clicked {
    bay_trigger_action(bay, "CRS")
  }
  if sqr_resp.clicked {
    bay_trigger_action(bay, "SQR")
  }
  let tri_on = bay.ps2_tri || tri_resp.pressed
  let cir_on = bay.ps2_cir || cir_resp.pressed
  let crs_on = bay.ps2_crs || crs_resp.pressed
  let sqr_on = bay.ps2_sqr || sqr_resp.pressed

  p.circle(
    tri_r.centre(),
    br,
    fill=if tri_on { c_tri } else { @paint.Color::rgb(22, 25, 29) },
    stroke=@paint.Stroke::new(1.2, c_tri),
  )
  bay_draw_ps2_triangle(
    ui,
    tri_r.centre().x,
    tri_r.centre().y,
    br * 0.54,
    if tri_on {
      @paint.Color::rgb(18, 22, 22)
    } else {
      c_tri
    },
  )

  p.circle(
    cir_r.centre(),
    br,
    fill=if cir_on { c_cir } else { @paint.Color::rgb(22, 25, 29) },
    stroke=@paint.Stroke::new(1.2, c_cir),
  )
  p.circle(
    cir_r.centre(),
    br * 0.48,
    stroke=@paint.Stroke::new(
      1.6,
      if cir_on {
        @paint.Color::rgb(18, 22, 22)
      } else {
        c_cir
      },
    ),
  )

  p.circle(
    crs_r.centre(),
    br,
    fill=if crs_on { c_crs } else { @paint.Color::rgb(22, 25, 29) },
    stroke=@paint.Stroke::new(1.2, c_crs),
  )
  bay_draw_ps2_cross(
    ui,
    crs_r.centre().x,
    crs_r.centre().y,
    br * 0.54,
    if crs_on {
      @paint.Color::rgb(18, 22, 22)
    } else {
      c_crs
    },
  )

  p.circle(
    sqr_r.centre(),
    br,
    fill=if sqr_on { c_sqr } else { @paint.Color::rgb(22, 25, 29) },
    stroke=@paint.Stroke::new(1.2, c_sqr),
  )
  let sq = br * 0.78
  p.rect(
    rect_of(sqr_r.centre().x - sq * 0.5, sqr_r.centre().y - sq * 0.5, sq, sq),
    stroke=@paint.Stroke::new(
      1.5,
      if sqr_on {
        @paint.Color::rgb(18, 22, 22)
      } else {
        c_sqr
      },
    ),
  )

  // Twin analog thumbsticks (bottom-center).
  let sr = @emath.clamp(pad_rect.height() * 0.115, 13.0, 20.0)
  let lsc : @emath.Vec2 = {
    x: pad_rect.centre().x - sr * 1.9,
    y: pad_rect.max.y - sr - 14.0,
  }
  let rsc : @emath.Vec2 = {
    x: pad_rect.centre().x + sr * 1.9,
    y: pad_rect.max.y - sr - 14.0,
  }
  let lx_off = ((if r_on { 1.0 } else { 0.0 }) - (if l_on { 1.0 } else { 0.0 })) *
    5.0
  let ly_off = ((if d_on { 1.0 } else { 0.0 }) - (if u_on { 1.0 } else { 0.0 })) *
    5.0
  let rx_off = (
      (if cir_on { 1.0 } else { 0.0 }) - (if sqr_on { 1.0 } else { 0.0 })
    ) *
    5.0
  let ry_off = (
      (if crs_on { 1.0 } else { 0.0 }) - (if tri_on { 1.0 } else { 0.0 })
    ) *
    5.0
  p.circle(
    lsc,
    sr,
    fill=@paint.Color::rgb(14, 16, 18),
    stroke=@paint.Stroke::new(1.0, @paint.Color::rgb(78, 86, 94)),
  )
  p.circle(
    { x: lsc.x + lx_off, y: lsc.y + ly_off, },
    sr * 0.72,
    fill=@paint.Color::rgb(52, 58, 64),
  )
  p.circle(
    rsc,
    sr,
    fill=@paint.Color::rgb(14, 16, 18),
    stroke=@paint.Stroke::new(1.0, @paint.Color::rgb(78, 86, 94)),
  )
  p.circle(
    { x: rsc.x + rx_off, y: rsc.y + ry_off, },
    sr * 0.72,
    fill=@paint.Color::rgb(52, 58, 64),
  )

  // Embedded console mini-game CRT screen on the right (or bottom on narrow).
  p.rect(
    mon_rect,
    fill=@paint.Color::rgb(13, 18, 20),
    stroke=@paint.Stroke::new(1.2, if focused { look.teal } else { look.rule }),
    corner=@paint.Corner::same(8.0),
  )
  let scr = mon_rect.shrink(10.0)
  draw_text(
    ui,
    scr.min.x,
    scr.min.y,
    "CRT // LIVE VECTOR",
    mono(8.2),
    look.teal,
  )
  |> ignore
  draw_text_right(
    ui,
    scr.max.x,
    scr.min.y,
    "SCORE " + bay.ps2_score.to_string(),
    mono(8.6),
    look.ochre,
  )
  let arena = rect_of(
    scr.min.x,
    scr.min.y + 18.0,
    scr.width(),
    scr.height() - 40.0,
  )
  if arena.height() > 28.0 && arena.width() > 40.0 {
    p.rect(
      arena,
      fill=@paint.Color::rgb(9, 13, 15),
      stroke=@paint.Stroke::new(1.0, @paint.Color::rgb(36, 56, 56)),
    )
    draw_grid(ui, arena, 18.0, @paint.Color::rgba(85, 214, 194, 24))
    let pulse = if reduced { 0.0 } else { @math.sin(now * 4.5) * 2.5 }
    let tx = arena.min.x + bay.ps2_tx * arena.width()
    let ty = arena.min.y + bay.ps2_ty * arena.height()
    p.circle(
      { x: tx, y: ty, },
      9.0 + pulse,
      stroke=@paint.Stroke::new(1.4, look.ochre),
    )
    p.circle({ x: tx, y: ty, }, 3.0, fill=look.ochre)
    let cx = arena.min.x + bay.ps2_px * arena.width()
    let cy = arena.min.y + bay.ps2_py * arena.height()
    let ring_col = if bay.ps2_flash > 0.2 { look.accent } else { look.teal }
    p.circle(
      { x: cx, y: cy, },
      7.0 + bay.ps2_flash * 6.0,
      stroke=@paint.Stroke::new(1.6, ring_col),
    )
    p.line(
      { x: cx - 10.0, y: cy, },
      { x: cx + 10.0, y: cy, },
      @paint.Stroke::new(1.0, ring_col),
    )
    p.line(
      { x: cx, y: cy - 10.0, },
      { x: cx, y: cy + 10.0, },
      @paint.Stroke::new(1.0, ring_col),
    )
    p.line(
      { x: cx, y: cy, },
      { x: tx, y: ty, },
      @paint.Stroke::new(1.0, @paint.Color::rgba(231, 195, 90, 56)),
    )
    // Click directly inside the CRT to steer the reticle.
    let a_resp = hit_rect(ui, arena, "ps2-arena", @hit.drag)
    if a_resp.pressed || a_resp.clicked {
      match ui.ctx().input().pointer() {
        Some(pt) => {
          bay.ps2_px = @emath.clamp(
            (pt.x - arena.min.x) / arena.width(),
            0.08,
            0.92,
          )
          bay.ps2_py = @emath.clamp(
            (pt.y - arena.min.y) / arena.height(),
            0.14,
            0.88,
          )
          if a_resp.clicked {
            bay_trigger_action(bay, "TAP")
          }
        }
        None => ()
      }
    }
  }
  draw_text(
    ui,
    scr.min.x,
    scr.max.y - 14.0,
    "CHORD " + bay.ps2_chord,
    mono(8.2),
    look.ink,
  )
  |> ignore
  draw_text_right(
    ui,
    scr.max.x,
    scr.max.y - 14.0,
    "HITS " + bay.ps2_hits.to_string(),
    mono(8.2),
    look.teal,
  )

  // Event log strip below controller (wide layouts).
  if wide && log_rect.height() > 40.0 {
    p.rect(
      log_rect,
      fill=look.inset,
      stroke=@paint.Stroke::new(1.0, look.rule),
      corner=@paint.Corner::same(2.0),
    )
    let mut ly = log_rect.min.y + 8.0
    draw_text(
      ui,
      log_rect.min.x + 10.0,
      ly,
      "INPUT BUS // CONSOLE LOG",
      mono(8.0),
      look.accent,
    )
    |> ignore
    ly += 15.0
    let count = bay.ps2_log.length()
    for i in 0..<count {
      let idx = count - 1 - i
      if ly + 12.0 > log_rect.max.y - 4.0 {
        break
      }
      draw_text_in(
        ui,
        log_rect.min.x + 10.0,
        ly,
        bay.ps2_log[idx],
        mono(8.4),
        if i == 0 {
          look.teal
        } else {
          look.muted
        },
        log_rect.shrink(4.0),
      )
      ly += 13.0
    }
  }
}

///|
fn bay_device_view(
  bay : DeviceBayState,
  kind : Int32,
  width : Double,
) -> @view.View {
  let w = @emath.clamp(width - 16.0, 96.0, 320.0)
  if kind == 0 {
    // Phone compact view bound to shared state.
    @view.column([
      @view.row([
        @view.badge(if bay.sync_live { "LIVE" } else { "HOLD" }),
        @view.badge(
          fmt_int(bay.sync_level * 100.0) + "%",
          tone=@ctx.Tone::Plain,
        ),
      ]),
      @view.switch(htag(801), bay.sync_live),
      @view.slider(htag(803), bay.sync_level, width=w),
      @view.progress(bay.sync_gain, label="gain"),
      @view.row([
        @view.accent_button("SYNC", htag(805)),
        @view.quiet_button("RST", htag(806)),
      ]),
    ])
  } else if kind == 1 {
    // Tablet balanced view.
    let content = if bay.sync_tab == 0 {
      @view.column([
        @view.checkbox("Stream live", htag(801), bay.sync_live),
        @view.checkbox("Alert gate", htag(802), bay.sync_alert),
        @view.slider(htag(803), bay.sync_level, width=w),
        @view.slider(htag(804), bay.sync_gain, width=w),
      ])
    } else {
      @view.column([
        @view.edit(bay.sync_note, htag(807), hint="node note", width=w),
        @view.progress(bay.sync_level, label="load"),
        @view.caption("broadcasts " + bay.sync_clicks.to_string()),
      ])
    }
    @view.column([
      @view.tabs(["CTRL", "NOTE"], htag(810), bay.sync_tab),
      content,
      @view.row([
        @view.accent_button("PUSH", htag(805)),
        @view.button("RESET", htag(806)),
      ]),
    ])
  } else {
    // Desktop workstation view.
    @view.column([
      @view.tabs(["MONITOR", "FORM"], htag(810), bay.sync_tab),
      if bay.sync_tab == 0 {
        @view.column([
          @view.row([
            @view.badge(if bay.sync_live { "ONLINE" } else { "PAUSED" }),
            @view.badge(
              if bay.sync_alert {
                "ALERT"
              } else {
                "NOMINAL"
              },
              tone=@ctx.Tone::Plain,
            ),
            @view.spinner(bay.sync_level),
          ]),
          @view.progress(bay.sync_level, label="frame"),
          @view.slider(htag(803), bay.sync_level, width=w),
          @view.slider(htag(804), bay.sync_gain, width=w),
        ])
      } else {
        @view.column([
          @view.checkbox("Auto live sync", htag(801), bay.sync_live),
          @view.checkbox("Arm alert gate", htag(802), bay.sync_alert),
          @view.edit(bay.sync_note, htag(807), hint="device tag", width=w),
        ])
      },
      @view.row([
        @view.accent_button("BROADCAST", htag(805)),
        @view.quiet_button("RESET", htag(806)),
      ]),
      @view.caption(
        "sync " + bay.sync_clicks.to_string() + " · " + bay.sync_note,
      ),
    ])
  }
}

///|
fn bay_draw_device_trio(
  ui : @ctx.Ui,
  bay : DeviceBayState,
  outer : @emath.Rect,
  look : Look,
  zh : Bool,
) -> Unit {
  let title = if zh {
    "手机 · 平板 · 电脑联动台"
  } else {
    "PHONE + TABLET + PC SYNC TRIO"
  }
  let meta = if zh {
    "同一状态 · 三端实时同步"
  } else {
    "ONE STATE · THREE LIVE INTERPS"
  }
  let body = draw_panel(ui, outer, look, "IO", title, meta)
  let p = ui.painter()
  let gap = 14.0
  let stack = body.width() < 440.0
  let (phone_r, tab_r, pc_r) = if stack {
    let h3 = (body.height() - gap * 2.0) / 3.0
    (
      rect_of(body.min.x, body.min.y, body.width(), h3),
      rect_of(body.min.x, body.min.y + h3 + gap, body.width(), h3),
      rect_of(body.min.x, body.min.y + (h3 + gap) * 2.0, body.width(), h3),
    )
  } else {
    let pw = body.width() * 0.24
    let tw = body.width() * 0.34
    let dw = body.width() - pw - tw - gap * 2.0
    (
      rect_of(body.min.x, body.min.y + 8.0, pw, body.height() - 16.0),
      rect_of(
        body.min.x + pw + gap,
        body.min.y + 18.0,
        tw,
        body.height() - 32.0,
      ),
      rect_of(
        body.min.x + pw + tw + gap * 2.0,
        body.min.y,
        dw,
        body.height() - 26.0,
      ),
    )
  }

  let bezel = if look.dark {
    @paint.Color::rgb(16, 20, 22)
  } else {
    @paint.Color::rgb(34, 38, 42)
  }

  // Phone bezel.
  p.rect(
    phone_r,
    fill=bezel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(16.0),
  )
  p.rect(
    rect_of(phone_r.centre().x - 20.0, phone_r.min.y + 6.0, 40.0, 4.0),
    fill=@paint.Color::rgb(58, 64, 70),
    corner=@paint.Corner::same(2.0),
  )
  let p_scr = rect_of(
    phone_r.min.x + 8.0,
    phone_r.min.y + 18.0,
    phone_r.width() - 16.0,
    phone_r.height() - 32.0,
  )
  p.rect(
    p_scr,
    fill=look.bg,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(8.0),
  )
  p.rect(
    rect_of(phone_r.centre().x - 24.0, phone_r.max.y - 9.0, 48.0, 3.0),
    fill=@paint.Color::rgb(96, 102, 108),
    corner=@paint.Corner::same(2.0),
  )
  let p_in = p_scr.shrink(6.0)
  let p_view = bay_device_view(bay, 0, p_in.width())
  ui.cell(
    ui.next_id("bay-phone-cell"),
    p_in,
    fn(sub) { bay.phone_interp.show_at(sub, p_in, [p_view]) },
    clip=p_in,
  )
  for ev in bay.phone_interp.events() {
    bay_apply_sync_event(bay, ev)
  }

  // Tablet bezel.
  p.rect(
    tab_r,
    fill=bezel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(12.0),
  )
  p.circle({ x: tab_r.centre().x, y: tab_r.min.y + 7.0, }, 2.2, fill=look.teal)
  let t_scr = rect_of(
    tab_r.min.x + 10.0,
    tab_r.min.y + 16.0,
    tab_r.width() - 20.0,
    tab_r.height() - 28.0,
  )
  p.rect(
    t_scr,
    fill=look.bg,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(4.0),
  )
  let t_in = t_scr.shrink(8.0)
  let t_view = bay_device_view(bay, 1, t_in.width())
  ui.cell(
    ui.next_id("bay-tablet-cell"),
    t_in,
    fn(sub) { bay.tab_interp.show_at(sub, t_in, [t_view]) },
    clip=t_in,
  )
  for ev in bay.tab_interp.events() {
    bay_apply_sync_event(bay, ev)
  }

  // Desktop monitor + stand.
  p.rect(
    pc_r,
    fill=bezel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(6.0),
  )
  if !stack {
    let neck = rect_of(pc_r.centre().x - 16.0, pc_r.max.y, 32.0, 18.0)
    p.rect(neck, fill=@paint.Color::rgb(64, 70, 76))
    p.rect(
      rect_of(pc_r.centre().x - 56.0, pc_r.max.y + 16.0, 112.0, 7.0),
      fill=@paint.Color::rgb(46, 52, 58),
      corner=@paint.Corner::same(2.0),
    )
  }
  let d_scr = rect_of(
    pc_r.min.x + 9.0,
    pc_r.min.y + 10.0,
    pc_r.width() - 18.0,
    pc_r.height() - 24.0,
  )
  p.rect(
    d_scr,
    fill=look.bg,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let d_in = d_scr.shrink(10.0)
  let d_view = bay_device_view(bay, 2, d_in.width())
  ui.cell(
    ui.next_id("bay-pc-cell"),
    d_in,
    fn(sub) { bay.pc_interp.show_at(sub, d_in, [d_view]) },
    clip=d_in,
  )
  for ev in bay.pc_interp.events() {
    bay_apply_sync_event(bay, ev)
  }

  // Sync link buses between devices (wide layouts).
  if !stack {
    let ly = phone_r.centre().y
    p.line(
      { x: phone_r.max.x, y: ly, },
      { x: tab_r.min.x, y: ly, },
      @paint.Stroke::new(1.5, look.accent),
    )
    p.line(
      { x: tab_r.max.x, y: ly, },
      { x: pc_r.min.x, y: ly, },
      @paint.Stroke::new(1.5, look.teal),
    )
    p.circle(
      { x: (phone_r.max.x + tab_r.min.x) * 0.5, y: ly, },
      3.0,
      fill=look.accent,
    )
    p.circle(
      { x: (tab_r.max.x + pc_r.min.x) * 0.5, y: ly, },
      3.0,
      fill=look.teal,
    )
  }
  draw_text(
    ui,
    phone_r.min.x + 4.0,
    phone_r.max.y + 3.0,
    "PHONE",
    mono(7.2),
    look.muted,
  )
  |> ignore
  draw_text(
    ui,
    tab_r.min.x + 4.0,
    tab_r.max.y + 3.0,
    "TABLET",
    mono(7.2),
    look.muted,
  )
  |> ignore
}

///|
/// Full multi-device interactive hardware bay rendered inside a page slot.
fn draw_device_bay_in(
  ui : @ctx.Ui,
  bay : DeviceBayState,
  outer : @emath.Rect,
  look : Look,
  zh : Bool,
  focused : Bool,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  ignore(dt)
  let p = ui.painter()
  let tab_h = 30.0
  let tabs : Array[String] = if zh {
    ["全部联动", "PS2 手柄", "三端同步"]
  } else {
    ["ALL DEVICES", "PS2 DECK", "PHONE / TAB / PC"]
  }
  let mut tx = outer.min.x
  for i, label in tabs {
    let lw = tracked_width(ui, label, mono(8.4), 0.7)
    let r = rect_of(tx, outer.min.y, lw + 22.0, tab_h - 4.0)
    let resp = hit_rect(ui, r, "bay-tab-" + i.to_string(), @hit.click)
    let active = bay.bay_tab == i
    p.rect(
      r,
      fill=if active {
        look.accent
      } else if resp.hovered {
        look.panel
      } else {
        look.inset
      },
      stroke=@paint.Stroke::new(
        1.0,
        if active {
          look.accent
        } else {
          look.rule
        },
      ),
      corner=@paint.Corner::same(2.0),
    )
    draw_tracked(
      ui,
      r.min.x + 11.0,
      r.min.y + 7.5,
      label,
      mono(8.4),
      if active {
        accent_ink(look)
      } else {
        look.ink
      },
      0.7,
    )
    |> ignore
    if resp.clicked {
      bay.bay_tab = i
    }
    tx += r.width() + 8.0
  }
  if outer.width() > 520.0 {
    draw_text_right(
      ui,
      outer.max.x,
      outer.min.y + 8.0,
      "EVENT  " + bay.last_event,
      mono(8.2),
      look.muted,
    )
  }
  let work = rect_of(
    outer.min.x,
    outer.min.y + tab_h + 6.0,
    outer.width(),
    outer.height() - tab_h - 6.0,
  )
  if bay.bay_tab == 1 {
    bay_draw_ps2_deck(ui, bay, work, look, zh, focused, now, reduced)
  } else if bay.bay_tab == 2 {
    bay_draw_device_trio(ui, bay, work, look, zh)
  } else if work.width() >= 900.0 {
    let gap = 14.0
    let left_w = work.width() * 0.49
    bay_draw_ps2_deck(
      ui,
      bay,
      rect_of(work.min.x, work.min.y, left_w, work.height()),
      look,
      zh,
      focused,
      now,
      reduced,
    )
    bay_draw_device_trio(
      ui,
      bay,
      rect_of(
        work.min.x + left_w + gap,
        work.min.y,
        work.width() - left_w - gap,
        work.height(),
      ),
      look,
      zh,
    )
  } else {
    let gap = 14.0
    let h1 = (work.height() - gap) * 0.50
    bay_draw_ps2_deck(
      ui,
      bay,
      rect_of(work.min.x, work.min.y, work.width(), h1),
      look,
      zh,
      focused,
      now,
      reduced,
    )
    bay_draw_device_trio(
      ui,
      bay,
      rect_of(
        work.min.x,
        work.min.y + h1 + gap,
        work.width(),
        work.height() - h1 - gap,
      ),
      look,
      zh,
    )
  }
}

///|
/// Compact live interactive moonegui studio mounted directly inside the hero
/// masthead so above-the-fold visitors immediately touch real widgets & gauges.
fn draw_hero_live_in(
  ui : @ctx.Ui,
  home : HomeState,
  bay : DeviceBayState,
  outer : @emath.Rect,
  look : Look,
  zh : Bool,
  now : Double,
  reduced : Bool,
) -> Unit {
  let title = if zh { "实时组件台" } else { "LIVE SELF-HOSTED UI" }
  let meta = "FRAME " +
    home.frames.to_string() +
    " · " +
    home.shapes.to_string() +
    " SH"
  let body = draw_panel(ui, outer, look, "UI", title, meta)
  let p = ui.painter()

  // Live animated mode strip.
  let labels : Array[String] = if zh {
    ["仪表", "控件", "树"]
  } else {
    ["BI", "FORM", "VIEW"]
  }
  let mut tx = body.min.x
  for i, lbl in labels {
    let r = rect_of(tx, body.min.y, 58.0, 22.0)
    let resp = hit_rect(ui, r, "hero-tab-" + i.to_string(), @hit.click)
    let on = bay.hero_tab == i
    p.rect(
      r,
      fill=if on {
        look.accent
      } else if resp.hovered {
        look.inset
      } else {
        look.bg
      },
      stroke=@paint.Stroke::new(1.0, if on { look.accent } else { look.rule }),
      corner=@paint.Corner::same(2.0),
    )
    draw_text_center(
      ui,
      r.centre().x,
      r.min.y + 5.0,
      lbl,
      mono(8.2),
      if on {
        accent_ink(look)
      } else {
        look.ink
      },
    )
    if resp.clicked {
      bay.hero_tab = i
    }
    tx += 64.0
  }
  draw_text_right(
    ui,
    body.max.x,
    body.min.y + 5.0,
    if home.auto {
      "LIVE LOOP"
    } else {
      "PAUSED"
    },
    mono(8.0),
    if home.auto {
      look.teal
    } else {
      look.muted
    },
  )

  let inner = rect_of(
    body.min.x,
    body.min.y + 30.0,
    body.width(),
    body.height() - 30.0,
  )
  if bay.hero_tab == 0 {
    // BI gauges + live sparkline.
    let wave = if reduced || !home.auto {
      0.55
    } else {
      0.45 + 0.35 * @math.sin(now * 2.2)
    }
    let gr = @emath.clamp(inner.width() * 0.105, 22.0, 32.0)
    let gcy = inner.min.y + gr + 4.0
    let c1 = inner.min.x + inner.width() * 0.18
    let c2 = inner.min.x + inner.width() * 0.50
    let c3 = inner.min.x + inner.width() * 0.82
    let load = @emath.clamp(home.shapes.to_double() / 320.0, 0.0, 1.0)
    let reuse = if home.rebuilt + home.reused == 0 {
      0.86
    } else {
      home.reused.to_double() / (home.rebuilt + home.reused).to_double()
    }
    draw_gauge(ui, c1, gcy, gr, load, "SHAPES", look, look.accent)
    draw_gauge(ui, c2, gcy, gr, reuse, "REUSE", look, look.teal)
    draw_gauge(
      ui,
      c3,
      gcy,
      gr,
      @emath.clamp(bay.sync_level * 0.6 + wave * 0.4, 0.0, 1.0),
      "SYNC",
      look,
      look.ochre,
    )
    let chart_y = gcy + gr + 16.0
    let chart_h = @emath.clamp(inner.max.y - chart_y - 34.0, 42.0, 96.0)
    let chart = rect_of(inner.min.x, chart_y, inner.width(), chart_h)
    p.rect(chart, fill=look.inset, stroke=@paint.Stroke::new(1.0, look.rule))
    let hist = home.history
    let n = if hist.length() > 36 { 36 } else { hist.length() }
    if n > 0 {
      let mut peak = 100.0
      for i in 0..<n {
        let v = hist[hist.length() - n + i]
        if v > peak {
          peak = v
        }
      }
      let bw = chart.width() / n.to_double()
      for i in 0..<n {
        let v = hist[hist.length() - n + i]
        let bh = @emath.clamp(v / peak, 0.08, 1.0) * (chart.height() - 8.0)
        p.rect(
          rect_of(
            chart.min.x + i.to_double() * bw + 1.0,
            chart.max.y - 3.0 - bh,
            @emath.clamp(bw - 1.5, 1.0, 12.0),
            bh,
          ),
          fill=if i == n - 1 { look.accent } else { look.teal },
        )
      }
    }
    let btn_y = chart.max.y + 8.0
    let b1 = rect_of(inner.min.x, btn_y, 112.0, 24.0)
    let r1 = hit_rect(ui, b1, "hero-pulse", @hit.click)
    draw_key(
      ui,
      b1,
      look,
      if home.auto {
        "PAUSE LOOP"
      } else {
        "RESUME LOOP"
      },
      r1.pressed,
      r1.hovered,
    )
    if r1.clicked {
      home.auto = !home.auto
      bay.hero_pulse = 1.0
    }
    draw_text_right(
      ui,
      inner.max.x,
      btn_y + 6.0,
      "LVL " +
      fmt_int(bay.sync_level * 100.0) +
      "%  PS2 " +
      bay.ps2_score.to_string(),
      mono(8.2),
      look.muted,
    )
  } else if bay.hero_tab == 1 {
    let fw = inner.width()
    ui.cell(ui.next_id("hero-form-cell"), inner, fn(sub) {
      let (lv, _) = @widget.switch(sub, bay.sync_live, salt="hl-live")
      bay.sync_live = lv
      let (ag, _) = @widget.checkbox(sub, "Alert gate armed", bay.sync_alert)
      bay.sync_alert = ag
      let (sv, _) = @widget.slider(
        sub,
        bay.sync_level,
        width=@emath.clamp(fw - 8.0, 100.0, 320.0),
        salt="hl-lvl",
      )
      bay.sync_level = sv
      let (gv, _) = @widget.slider(
        sub,
        bay.sync_gain,
        width=@emath.clamp(fw - 8.0, 100.0, 320.0),
        salt="hl-gain",
      )
      bay.sync_gain = gv
      let (nt, _) = @widget.edit(
        sub,
        bay.sync_note,
        hint="shared note",
        width=@emath.clamp(fw - 8.0, 100.0, 320.0),
        salt="hl-note",
      )
      bay.sync_note = nt
      if @widget.accent_button(sub, "SYNC TO PHONE / TAB / PC").clicked {
        bay.sync_clicks = bay.sync_clicks + 1
        bay_push_log(bay, "HERO  BROADCAST #" + bay.sync_clicks.to_string())
      }
    })
  } else {
    let v = bay_device_view(bay, 1, inner.width())
    ui.cell(
      ui.next_id("hero-tree-cell"),
      inner,
      fn(sub) { bay.hero_interp.show_at(sub, inner, [v]) },
      clip=inner,
    )
    for ev in bay.hero_interp.events() {
      bay_apply_sync_event(bay, ev)
    }
  }
}
