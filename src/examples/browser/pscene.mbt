// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#derive(Eq, Debug)
enum PageKind {
  Home
  Guide
  Api
  Showcase
}

///|
priv struct PageState {
  kind : PageKind
  mut home : HomeData
  mut guide : GuideData
  mut showcase : ShowcaseData
  mut api : ApiData
  mut api_query : String
  mut layout : PgLayout
  mut layout_dirty : Bool
  mut layout_w : Double
  mut layout_lang : String
  mut layout_q : String
  mut layout_ver : Int32
  mut data_ver : Int32
  mut scroll : Double
  mut target : Double
  mut pending_anchor : String
  mut copy_buf : String
  mut typing : Bool
  mut prev_typing : Bool
  mut rail_drag : Bool
  mut rail_grab : Double
  mut rail_hover : Bool
  mut desk_focus : Bool
  mut bay_focus : Bool
  mut home_slot_screen : @emath.Rect
  mut bay_slot_screen : @emath.Rect
  mut desk_slot_screen : @emath.Rect
  home_state : HomeState
  bay : DeviceBayState
  desk : TypewriterDesk
  wall : WallState
  lab : LabState
  mut lab_draft : String
}

///|
fn page_lab_html_sample() -> String {
  "<section>\n  <h1>Live Frame</h1>\n  <p>An HTML subset compiled to a View tree and drawn by the interpreter.</p>\n  <div style=\"flex-direction: row\">\n    <button class=\"accent\" data-tag=\"10\">Run</button>\n    <button data-tag=\"11\">Hold</button>\n    <input type=\"checkbox\" data-label=\"Auto\" data-tag=\"12\" checked />\n  </div>\n  <hr />\n  <input type=\"text\" value=\"Ada\" placeholder=\"name\" data-tag=\"13\" />\n  <input type=\"range\" value=\"0.42\" min=\"0\" max=\"1\" data-tag=\"14\" />\n</section>"
}

///|
fn page_lab_dsl_sample() -> String {
  "panel \"Operator\"\n  heading \"Live Frame\"\n  text \"Indentation builds the same View tree.\"\n  row\n    button \"Run\" 10\n    accent_button \"Push\" 11\n    quiet_button \"Hold\" 12\n  checkbox \"Auto sync\" 13 true\n  slider 0.42 14\n  edit \"Ada\" 15 \"operator name\"\n  progress 0.62 \"profile\""
}

///|
fn PageState::new(kind : PageKind) -> PageState {
  let lab = LabState::new()
  let html = page_lab_html_sample()
  lab.set_source("html", html)
  {
    kind,
    home: HomeData::empty(),
    guide: GuideData::empty(),
    showcase: ShowcaseData::empty(),
    api: ApiData::empty(),
    api_query: "",
    layout: PgLayout::empty(),
    layout_dirty: true,
    layout_w: -1.0,
    layout_lang: "",
    layout_q: "__init__",
    layout_ver: -1,
    data_ver: 0,
    scroll: 0.0,
    target: 0.0,
    pending_anchor: "",
    copy_buf: "",
    typing: false,
    prev_typing: false,
    rail_drag: false,
    rail_grab: 0.0,
    rail_hover: false,
    desk_focus: kind == Showcase,
    bay_focus: false,
    home_slot_screen: rect_of(0.0, 0.0, 0.0, 0.0),
    bay_slot_screen: rect_of(0.0, 0.0, 0.0, 0.0),
    desk_slot_screen: rect_of(0.0, 0.0, 0.0, 0.0),
    home_state: HomeState::new(),
    bay: DeviceBayState::new(),
    desk: TypewriterDesk::new(),
    wall: WallState::new(),
    lab,
    lab_draft: html,
  }
}

///|
fn PageState::set_content(self : PageState, text : String) -> Unit {
  match self.kind {
    Home => self.home = parse_home(text)
    Guide => self.guide = parse_guide(text)
    Api => self.api = parse_api(text)
    Showcase => self.showcase = parse_showcase(text)
  }
  self.data_ver = self.data_ver + 1
  self.layout_dirty = true
}

///|
fn PageState::set_anchor(self : PageState, anchor : String) -> Unit {
  self.pending_anchor = anchor
  self.layout_dirty = true
}

///|
fn PageState::take_clipboard(self : PageState) -> String {
  let out = self.copy_buf
  self.copy_buf = ""
  out
}

///|
fn pg_topbar(w : Double) -> Double {
  if w < 760.0 {
    104.0
  } else {
    68.0
  }
}

///|
fn pg_rect_intersect(a : @emath.Rect, b : @emath.Rect) -> @emath.Rect? {
  let x0 = if a.min.x > b.min.x { a.min.x } else { b.min.x }
  let y0 = if a.min.y > b.min.y { a.min.y } else { b.min.y }
  let x1 = if a.max.x < b.max.x { a.max.x } else { b.max.x }
  let y1 = if a.max.y < b.max.y { a.max.y } else { b.max.y }
  if x0 < x1 && y0 < y1 {
    Some(rect_of(x0, y0, x1 - x0, y1 - y0))
  } else {
    None
  }
}

///|
fn page_anchor_y(layout : PgLayout, id : String) -> Double? {
  for item in layout.anchors {
    if item.0 == id {
      return Some(item.1)
    }
  }
  None
}

///|
fn page_split_action(action : String) -> (String, String) {
  match action.split_once("\t") {
    Some(pair) => (pair.0.to_owned(), pair.1.to_owned())
    None => (action, "")
  }
}

///|
fn page_action(ps : PageState, cz : ChromeState, action : String) -> Unit {
  let (verb, arg) = page_split_action(action)
  if verb == "nav" || verb == "url" {
    cz.push(verb + "\t" + arg)
  } else if verb == "copy" {
    let idx = @string.parse_int(arg) catch { _ => -1 }
    if idx >= 0 && idx < ps.layout.copies.length() {
      ps.copy_buf = ps.layout.copies[idx]
      cz.push("copy")
    }
  } else if verb == "scroll" {
    ps.target = @string.parse_double(arg) catch { _ => 0.0 }
  } else if verb == "jump" || verb == "api-jump" {
    let anchor = if verb == "api-jump" { "pkg:" + arg } else { arg }
    match page_anchor_y(ps.layout, anchor) {
      Some(y) => {
        let top = pg_topbar(ps.layout_w)
        let dest = y - top - 18.0
        ps.target = if dest < 0.0 { 0.0 } else { dest }
      }
      None =>
        if verb == "api-jump" {
          ps.api_query = ""
          ps.pending_anchor = anchor
          ps.layout_dirty = true
          ps.scroll = 0.0
          ps.target = 0.0
        }
    }
  }
}

///|
fn page_switch_lab_mode(ps : PageState, mode : String) -> Unit {
  if ps.lab.mode != mode {
    let src = if mode == "dsl" {
      page_lab_dsl_sample()
    } else {
      page_lab_html_sample()
    }
    ps.lab_draft = src
    ps.lab.set_source(mode, src)
  }
}

///|
fn page_ensure_layout(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  width : Double,
  height : Double,
  look : Look,
) -> Unit {
  let need = ps.layout_dirty ||
    ps.layout_w != width ||
    ps.layout_lang != cz.lang ||
    ps.layout_q != ps.api_query ||
    ps.layout_ver != ps.data_ver
  if !need {
    return
  }
  let zh = cz.lang == "zh"
  let topbar = pg_topbar(width)
  match ps.kind {
    Home =>
      ps.layout = pg_build_home(
        ui,
        ps.home,
        width,
        height,
        look,
        zh,
        topbar,
        cz.version,
        cz.packages,
        cz.decls,
      )
    Guide =>
      ps.layout = pg_build_guide(
        ui,
        ps.guide,
        width,
        height,
        look,
        zh,
        topbar,
        cz.version,
        cz.packages,
        cz.decls,
      )
    Api =>
      ps.layout = pg_build_api(
        ui,
        ps.api,
        ps.api_query,
        width,
        height,
        look,
        zh,
        topbar,
        cz.version,
        cz.packages,
        cz.decls,
      )
    Showcase =>
      ps.layout = pg_build_showcase(
        ui,
        ps.showcase,
        width,
        height,
        look,
        zh,
        topbar,
        cz.version,
        cz.packages,
        cz.decls,
      )
  }
  ps.layout_w = width
  ps.layout_lang = cz.lang
  ps.layout_q = ps.api_query
  ps.layout_ver = ps.data_ver
  ps.layout_dirty = false
  let max_s = if ps.layout.height - height > 0.0 {
    ps.layout.height - height
  } else {
    0.0
  }
  if ps.scroll > max_s {
    ps.scroll = max_s
  }
  if ps.target > max_s {
    ps.target = max_s
  }
  if ps.target < 0.0 {
    ps.target = 0.0
  }
}

///|
fn page_draw_bg(
  ui : @ctx.Ui,
  width : Double,
  height : Double,
  look : Look,
) -> Unit {
  let p = ui.painter()
  p.rect(rect_of(0.0, 0.0, width, height), fill=look.bg)
  draw_grid(ui, rect_of(0.0, 0.0, width, height), 72.0, fade(look.rule, 0.12))
}

///|
fn page_draw_api_search_field(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  field : @emath.Rect,
  look : Look,
) -> Unit {
  ignore(look)
  let zh = cz.lang == "zh"
  let mut newq = ps.api_query
  let mut focused = false
  let cell_rect = rect_of(field.min.x, field.min.y, field.width(), 30.0)
  ui.cell(ui.next_id("api-search-cell"), cell_rect, fn(sub) {
    let (v, resp) = @widget.edit(
      sub,
      ps.api_query,
      hint=if zh {
        "筛选声明名称或包…"
      } else {
        "Filter declarations by name or package…"
      },
      width=field.width(),
      salt="api-search",
    )
    newq = v
    focused = resp.focused
  })
  if focused {
    ps.typing = true
  }
  if newq != ps.api_query {
    ps.api_query = newq
    ps.layout_dirty = true
    ps.scroll = 0.0
    ps.target = 0.0
  }
}

///|
fn page_draw_api_search_slot(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  rect : @emath.Rect,
  look : Look,
) -> Unit {
  let zh = cz.lang == "zh"
  draw_tracked(
    ui,
    rect.min.x,
    rect.min.y,
    if zh {
      "筛选"
    } else {
      "FILTER"
    },
    mono(8.2),
    look.muted,
    0.9,
  )
  |> ignore
  page_draw_api_search_field(
    ui,
    ps,
    cz,
    rect_of(rect.min.x, rect.min.y + 16.0, rect.width(), 32.0),
    look,
  )
}

///|
fn page_short_pkg(name : String) -> String {
  let parts = name.split("/").to_array()
  let n = parts.length()
  if n > 0 {
    parts[n - 1].to_owned()
  } else {
    name
  }
}

///|
fn page_draw_api_sidebar(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  width : Double,
  height : Double,
  start_y : Double,
  look : Look,
) -> Unit {
  let zh = cz.lang == "zh"
  let gutter = @emath.clamp(width * 0.06, 28.0, 72.0)
  let wrap = if width - gutter > 1180.0 { 1180.0 } else { width - gutter }
  let x0 = (width - wrap) / 2.0
  let sw = 236.0
  let mut y = start_y
  draw_tracked(
    ui,
    x0,
    y,
    if zh {
      "筛选"
    } else {
      "FILTER"
    },
    mono(8.2),
    look.muted,
    0.9,
  )
  |> ignore
  y += 16.0
  page_draw_api_search_field(ui, ps, cz, rect_of(x0, y, sw, 32.0), look)
  y += 42.0
  ui
  .painter()
  .line({ x: x0, y, }, { x: x0 + sw, y, }, @paint.Stroke::new(1.0, look.rule))
  y += 14.0
  draw_tracked(
    ui,
    x0,
    y,
    if zh {
      "包"
    } else {
      "PACKAGES"
    },
    mono(8.4),
    look.muted,
    1.0,
  )
  |> ignore
  let total = ps.api.pkgs.length().to_string()
  draw_text_right(ui, x0 + sw, y, total, mono(8.4), look.muted)
  y += 20.0
  // Active package: the last anchor above a third of the viewport.
  let probe = ps.scroll + height * 0.32
  let mut active = ""
  for item in ps.layout.anchors {
    if item.0.has_prefix("pkg:") && item.1 <= probe {
      active = item.0
    }
  }
  let p = ui.painter()
  for i, pkg in ps.api.pkgs {
    let r = rect_of(x0 - 6.0, y - 4.0, sw + 10.0, 22.0)
    let resp = hit_rect(ui, r, "api-side-" + i.to_string(), @hit.click)
    if resp.hovered {
      cz.hot = true
    }
    if resp.clicked {
      page_action(ps, cz, "api-jump\t" + pkg.name)
    }
    let is_active = "pkg:" + pkg.name == active
    if is_active {
      p.rect(rect_of(x0 - 10.0, y + 1.0, 3.0, 12.0), fill=look.accent)
    }
    draw_text(
      ui,
      x0,
      y,
      page_short_pkg(pkg.name),
      mono(9.8),
      if is_active || resp.hovered {
        look.accent
      } else {
        look.ink
      },
    )
    |> ignore
    draw_text_right(
      ui,
      x0 + sw,
      y + 1.0,
      pkg.entries.length().to_string(),
      mono(8.4),
      look.muted,
    )
    y += 23.0
  }
}

///|
fn page_draw_lab_slot(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  rect : @emath.Rect,
  look : Look,
  now : Double,
) -> Unit {
  ignore(now)
  let zh = cz.lang == "zh"
  let outer = rect.shrink(2.0)
  let meta = if ps.lab.mode == "dsl" { "VIEW DSL" } else { "HTML SUBSET" }
  let body = draw_panel(ui, outer, look, "LAB", "SOURCE LAB", meta)
  let narrow = outer.width() < 760.0
  let gap = if narrow { 10.0 } else { 16.0 }
  let (edit_pane, prev_pane) = if narrow {
    let eh = body.height() * 0.48
    (
      rect_of(body.min.x, body.min.y, body.width(), eh),
      rect_of(
        body.min.x,
        body.min.y + eh + gap,
        body.width(),
        body.height() - eh - gap,
      ),
    )
  } else {
    let ew = (body.width() - gap) * 0.46
    (
      rect_of(body.min.x, body.min.y, ew, body.height()),
      rect_of(
        body.min.x + ew + gap,
        body.min.y,
        body.width() - ew - gap,
        body.height(),
      ),
    )
  }
  // Editor pane.
  let p = ui.painter()
  p.rect(
    edit_pane,
    fill=look.panel,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let bar_h = 30.0
  let mut cx = edit_pane.min.x + 10.0
  let label_font = mono(8.8)
  let src_label = if zh { "源码" } else { "SOURCE" }
  draw_tracked(
    ui,
    cx,
    edit_pane.min.y + 9.0,
    src_label,
    label_font,
    look.muted,
    1.0,
  )
  |> ignore
  cx += tracked_width(ui, src_label, label_font, 1.0) + 14.0
  let modes : Array[(String, String)] = [
    ("html", "HTML SUBSET"),
    ("dsl", "VIEW DSL"),
  ]
  for item in modes {
    let mode = item.0
    let label = item.1
    let active = ps.lab.mode == mode
    let lw = tracked_width(ui, label, mono(8.0), 0.5)
    let r = rect_of(cx, edit_pane.min.y + 5.0, lw + 16.0, 20.0)
    let resp = hit_rect(ui, r, "lab-mode-" + mode, @hit.click)
    if resp.hovered {
      cz.hot = true
    }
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
      r.min.x + 8.0,
      r.min.y + 6.0,
      label,
      mono(8.0),
      if active {
        accent_ink(look)
      } else {
        look.muted
      },
      0.5,
    )
    |> ignore
    if resp.clicked && !active {
      page_switch_lab_mode(ps, mode)
    }
    cx += r.width() + 6.0
  }
  let foot_h = 22.0
  let ed = rect_of(
    edit_pane.min.x + 10.0,
    edit_pane.min.y + bar_h + 4.0,
    edit_pane.width() - 20.0,
    edit_pane.height() - bar_h - foot_h - 14.0,
  )
  p.rect(
    ed,
    fill=look.inset,
    stroke=@paint.Stroke::new(1.0, look.rule),
    corner=@paint.Corner::same(2.0),
  )
  let inner = rect_of(
    ed.min.x + 6.0,
    ed.min.y + 6.0,
    ed.width() - 12.0,
    ed.height() - 12.0,
  )
  let line_h = ui.line_height()
  let rows_raw = ((inner.height() - 16.0) / line_h).to_int()
  let rows = if rows_raw < 2 { 2 } else { rows_raw }
  let mut new_text = ps.lab_draft
  let mut focused = false
  let fw = inner.width()
  ui.cell(ui.next_id("lab-edit-cell"), inner, fn(sub) {
    let (v, resp) = @widget.text_area(
      sub,
      ps.lab_draft,
      rows~,
      width=fw,
      salt="lab-src",
    )
    new_text = v
    focused = resp.focused
  })
  if focused {
    ps.typing = true
  }
  if new_text != ps.lab_draft {
    ps.lab_draft = new_text
    ps.lab.set_source(ps.lab.mode, new_text)
  }
  draw_text(
    ui,
    edit_pane.min.x + 12.0,
    edit_pane.max.y - 18.0,
    if zh {
      "编辑内容在下一帧编译。"
    } else {
      "Edits compile on the next frame."
    },
    sans(10.6),
    look.muted,
  )
  |> ignore
  let mode_text = "MODE · " +
    (if ps.lab.mode == "dsl" { "VIEW DSL" } else { "HTML SUBSET" })
  draw_text_right(
    ui,
    edit_pane.max.x - 12.0,
    edit_pane.max.y - 17.0,
    mode_text,
    mono(8.2),
    look.muted,
  )
  // Preview pane reuses the lab scene panel.
  draw_lab_in(ui, ps.lab, prev_pane, look)
}

///|
fn page_draw_slot(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  kind : PgSlot,
  rect : @emath.Rect,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  match kind {
    HeroLive =>
      draw_hero_live_in(
        ui,
        ps.home_state,
        ps.bay,
        rect,
        look,
        cz.lang == "zh",
        now,
        reduced,
      )
    HomeDesk => {
      ps.home_slot_screen = rect
      draw_home_in(ui, ps.home_state, rect, look, now, dt, reduced)
    }
    DeviceBay => {
      ps.bay_slot_screen = rect
      draw_device_bay_in(
        ui,
        ps.bay,
        rect,
        look,
        cz.lang == "zh",
        ps.bay_focus,
        now,
        dt,
        reduced,
      )
    }
    TypewriterDesk => {
      ps.desk_slot_screen = rect
      draw_typewriter_in(ui, ps.desk, rect, look, now)
    }
    WidgetWall => draw_wall_in(ui, ps.wall, rect, look, now, reduced)
    SourceLab => page_draw_lab_slot(ui, ps, cz, rect, look, now)
    ApiSearch => page_draw_api_search_slot(ui, ps, cz, rect, look)
  }
}

///|
/// Draw one full canvas page: background, document items, dynamic exhibits,
/// fixed header, environment panel and the overlay rail. All scrolling and
/// interaction happen inside this one frame.
fn draw_page(
  ui : @ctx.Ui,
  ps : PageState,
  cz : ChromeState,
  width : Double,
  height : Double,
  look : Look,
  now : Double,
  dt : Double,
  reduced : Bool,
) -> Unit {
  ps.prev_typing = ps.typing
  ps.typing = false
  page_ensure_layout(ui, ps, cz, width, height, look)
  let topbar = pg_topbar(width)
  let max_s = if ps.layout.height - height > 0.0 {
    ps.layout.height - height
  } else {
    0.0
  }
  // Resolve a pending anchor after the layout exists.
  if ps.pending_anchor != "" {
    match page_anchor_y(ps.layout, ps.pending_anchor) {
      Some(y) => {
        let dest = y - topbar - 18.0
        let v = if dest < 0.0 { 0.0 } else { dest }
        let clamped = if v > max_s { max_s } else { v }
        ps.scroll = clamped
        ps.target = clamped
      }
      None => ()
    }
    ps.pending_anchor = ""
  }
  let input = ui.ctx().input()
  let pointer = input.pointer()
  let pad = @emath.clamp(width * 0.03, 14.0, 32.0)
  let env_rect = rect_of(
    width - (pad - 6.0) - 312.0,
    topbar + 4.0,
    312.0,
    352.0,
  )
  let env_block = cz.env_open &&
    (match pointer {
      Some(pt) => env_rect.contains(pt)
      None => false
    })
  // Wheel scroll (skipped while the pointer is inside the open env panel).
  let sc = input.scroll()
  if sc.y != 0.0 && !env_block && !ps.rail_drag {
    let next = ps.target + (0.0 - sc.y) * 16.0
    ps.target = if next < 0.0 {
      0.0
    } else if next > max_s {
      max_s
    } else {
      next
    }
  }
  // Clicking inside or outside an embedded machine decides whether the
  // keyboard drives its typewriter / PS2 console or scrolls the page.
  if input.pressed(@input.Btn::Primary) {
    match pointer {
      Some(pt) =>
        if ps.kind == Home {
          ps.bay_focus = ps.bay_slot_screen.contains(pt)
          ps.desk_focus = !ps.bay_focus && ps.home_slot_screen.contains(pt)
        } else if ps.kind == Showcase {
          ps.bay_focus = ps.bay_slot_screen.contains(pt)
          ps.desk_focus = !ps.bay_focus && ps.desk_slot_screen.contains(pt)
        }
      None => ()
    }
  }
  // Keyboard scrolling.
  if !ps.prev_typing && !cz.env_open {
    let step = height * 0.82
    let mut delta = 0.0
    if input.key_pressed(@input.Key::PageDown) {
      delta = step
    } else if input.key_pressed(@input.Key::PageUp) {
      delta = 0.0 - step
    } else if input.key_pressed(@input.Key::Down) {
      if !ps.bay_focus {
        delta = 64.0
      }
    } else if input.key_pressed(@input.Key::Up) {
      if !ps.bay_focus {
        delta = -64.0
      }
    } else if input.key_pressed(@input.Key::Space) {
      let machine = ps.kind == Home || ps.kind == Showcase
      if !machine || (!ps.desk_focus && !ps.bay_focus) {
        delta = step
      }
    } else if input.key_pressed(@input.Key::Home) {
      ps.target = 0.0
    } else if input.key_pressed(@input.Key::End) {
      ps.target = max_s
    }
    if delta != 0.0 {
      let next = ps.target + delta
      ps.target = if next < 0.0 {
        0.0
      } else if next > max_s {
        max_s
      } else {
        next
      }
    }
  }
  if input.key_pressed(@input.Key::Escape) && cz.env_open {
    cz.push("env\tclose")
  }
  // Overlay rail drag.
  let scrollable = max_s > 0.5
  let th = if scrollable {
    @emath.clamp(height / ps.layout.height * height, 40.0, height)
  } else {
    40.0
  }
  let travel = if height - th > 0.0 { height - th } else { 1.0 }
  let in_rail = match pointer {
    Some(pt) => pt.x >= width - 18.0
    None => false
  }
  if input.pressed(@input.Btn::Primary) && in_rail && scrollable {
    let py = match pointer {
      Some(pt) => pt.y
      None => 0.0
    }
    let thumb_top = if max_s > 0.0 { ps.scroll / max_s * travel } else { 0.0 }
    ps.rail_drag = true
    if py >= thumb_top && py <= thumb_top + th {
      ps.rail_grab = py - thumb_top
    } else {
      ps.rail_grab = th / 2.0
      let nt = @emath.clamp(py - ps.rail_grab, 0.0, travel)
      let v = nt / travel * max_s
      ps.scroll = v
      ps.target = v
    }
  }
  if ps.rail_drag {
    if !input.is_down(@input.Btn::Primary) {
      ps.rail_drag = false
    } else {
      match pointer {
        Some(pt) => {
          let nt = @emath.clamp(pt.y - ps.rail_grab, 0.0, travel)
          let v = nt / travel * max_s
          ps.scroll = v
          ps.target = v
        }
        None => ()
      }
    }
  }
  ps.rail_hover = scrollable && in_rail
  if reduced || ps.rail_drag {
    ps.scroll = ps.target
  } else {
    let diff = ps.target - ps.scroll
    if diff.abs() < 0.4 {
      ps.scroll = ps.target
    } else {
      ps.scroll = ps.scroll + diff * @emath.clamp(dt * 11.0, 0.0, 1.0)
    }
  }
  if ps.scroll < 0.0 {
    ps.scroll = 0.0
  }
  if ps.scroll > max_s {
    ps.scroll = max_s
  }
  let scroll = ps.scroll
  cz.scrolled = scroll > 4.0
  cz.rail_scroll = scroll
  cz.rail_total = ps.layout.height
  cz.rail_view = height
  cz.rail_drag = ps.rail_drag
  cz.rail_hover = ps.rail_hover
  // Background and clipped document drawing.
  ps.home_slot_screen = rect_of(0.0, 0.0, 0.0, 0.0)
  ps.bay_slot_screen = rect_of(0.0, 0.0, 0.0, 0.0)
  ps.desk_slot_screen = rect_of(0.0, 0.0, 0.0, 0.0)
  page_draw_bg(ui, width, height, look)
  let layout = ps.layout
  let clip = rect_of(0.0, topbar, width, height - topbar)
  let n_hits = layout.hits.length()
  let responses : Array[@hit.Response?] = []
  let seen : Array[Bool] = []
  for _ in 0..<n_hits {
    responses.push(None)
    seen.push(false)
  }
  let p = ui.painter()
  for item in layout.items {
    match item {
      Txt(x~, y~, text~, font~, color~, hit~, hot~) => {
        let sy = y - scroll
        if sy + 24.0 < topbar || sy > height + 8.0 {
          continue
        }
        let resp_opt = if hit >= 0 && hit < n_hits {
          if !seen[hit] {
            seen[hit] = true
            let hr = layout.hits[hit].rect.translate({
              x: 0.0,
              y: 0.0 - scroll,
            })
            let vis = pg_rect_intersect(hr, clip)
            let rr = match vis {
              Some(v) => {
                let r = hit_rect(ui, v, layout.hits[hit].salt, @hit.click)
                if r.hovered {
                  cz.hot = true
                }
                if r.clicked {
                  page_action(ps, cz, layout.hits[hit].action)
                }
                Some(r)
              }
              None => None
            }
            responses[hit] = rr
          }
          responses[hit]
        } else {
          None
        }
        let col = match resp_opt {
          Some(r) => if r.hovered { hot } else { color }
          None => color
        }
        draw_text(ui, x, sy, text, font, col) |> ignore
      }
      Tracked(x~, y~, text~, font~, color~, tracking~) => {
        let sy = y - scroll
        if sy + 22.0 < topbar || sy > height + 8.0 {
          continue
        }
        draw_tracked(ui, x, sy, text, font, color, tracking) |> ignore
      }
      Box(rect~, fill~, stroke~, sw~, corner~, hit~, hot_stroke~) => {
        let sr = rect.translate({ x: 0.0, y: 0.0 - scroll, })
        if sr.max.y < topbar || sr.min.y > height {
          continue
        }
        let resp_opt = if hit >= 0 && hit < n_hits {
          if !seen[hit] {
            seen[hit] = true
            let vis = pg_rect_intersect(sr, clip)
            let rr = match vis {
              Some(v) => {
                let r = hit_rect(ui, v, layout.hits[hit].salt, @hit.click)
                if r.hovered {
                  cz.hot = true
                }
                if r.clicked {
                  page_action(ps, cz, layout.hits[hit].action)
                }
                Some(r)
              }
              None => None
            }
            responses[hit] = rr
          }
          responses[hit]
        } else {
          None
        }
        let hovered = match resp_opt {
          Some(r) => r.hovered
          None => false
        }
        let st = if hovered && !hot_stroke.is_clear() {
          hot_stroke
        } else {
          stroke
        }
        let corner_same = @paint.Corner::same(corner)
        if fill.is_clear() {
          if !st.is_clear() && sw > 0.0 {
            p.rect(sr, stroke=@paint.Stroke::new(sw, st), corner=corner_same)
          }
        } else if st.is_clear() || sw <= 0.0 {
          p.rect(sr, fill~, corner=corner_same)
        } else {
          p.rect(
            sr,
            fill~,
            stroke=@paint.Stroke::new(sw, st),
            corner=corner_same,
          )
        }
      }
      Line(x0~, y0~, x1~, y1~, color~, sw~) => {
        if (y0 - scroll < topbar - 8.0 && y1 - scroll < topbar - 8.0) ||
          (y0 - scroll > height + 8.0 && y1 - scroll > height + 8.0) {
          continue
        }
        p.line(
          { x: x0, y: y0 - scroll, },
          { x: x1, y: y1 - scroll, },
          @paint.Stroke::new(sw, color),
        )
      }
      Dot(cx~, cy~, r~, fill~) => {
        let sy = cy - scroll
        if sy + r < topbar || sy - r > height {
          continue
        }
        p.circle({ x: cx, y: sy, }, r, fill~)
      }
      Mark(x~, y~, size~) => {
        let sy = y - scroll
        if sy + size < topbar || sy > height {
          continue
        }
        draw_mark(ui, rect_of(x, sy, size, size), look)
      }
      Slot(kind~, rect~) => {
        let sr = rect.translate({ x: 0.0, y: 0.0 - scroll, })
        if sr.max.y < topbar || sr.min.y > height {
          continue
        }
        page_draw_slot(ui, ps, cz, kind, sr, look, now, dt, reduced)
      }
    }
  }
  // API sidebar overlay (desktop).
  if ps.kind == Api && width >= 1000.0 && ps.api.loaded {
    // The sidebar scrolls with the masthead at first and then pins below the
    // header, aligned with the declaration list.
    let mut first_pkg_y = -1.0
    for anchor in ps.layout.anchors {
      if anchor.0.has_prefix("pkg:") {
        if first_pkg_y < 0.0 || anchor.1 < first_pkg_y {
          first_pkg_y = anchor.1
        }
      }
    }
    let pin = topbar + 18.0
    let start_y = if first_pkg_y >= 0.0 {
      let moving = first_pkg_y - scroll + 14.0
      if moving > pin {
        moving
      } else {
        pin
      }
    } else {
      pin
    }
    page_draw_api_sidebar(ui, ps, cz, width, height, start_y, look)
  }
  // Fixed chrome.
  draw_header(ui, cz, width, topbar, look)
  if cz.env_open {
    draw_env(ui, cz, env_rect, look)
  }
  // Overlay rail and a hit region so clicks on the rail are not seen by rows.
  draw_rail(ui, cz, width, height, look, dt, reduced)
  let rail_resp = hit_rect(
    ui,
    rect_of(width - 18.0, 0.0, 18.0, height),
    "page-rail",
    @hit.drag,
  )
  ignore(rail_resp)
  // Clicking the document while the env panel is open dismisses it.
  if cz.env_open && input.clicked(@input.Btn::Primary) {
    match pointer {
      Some(pt) =>
        if pt.y >= topbar && !env_rect.contains(pt) {
          cz.push("env\tclose")
        }
      None => ()
    }
  }
}
