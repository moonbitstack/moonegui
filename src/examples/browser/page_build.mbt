// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn pg_pick(pair : (String, String), zh : Bool) -> String {
  if zh {
    pair.1
  } else {
    pair.0
  }
}

///|
fn pg_finish(b : PgBuilder, height : Double) -> PgLayout {
  {
    items: b.items,
    hits: b.hits,
    copies: b.copies,
    anchors: b.anchors,
    height,
  }
}

///|
fn pg_add_masthead(ui : @ctx.Ui, b : PgBuilder, mast : MastData) -> Double {
  let look = b.look
  let zh = b.zh
  let mob = b.w < 900.0
  let left_w = if mob { b.wrap } else { b.wrap * 0.60 }
  let mut y = b.topbar + (if mob { 28.0 } else { 46.0 })
  let eyebrow = pg_pick(mast.eyebrow, zh)
  if eyebrow != "" {
    pg_add_eyebrow(ui, b, b.x0, y, eyebrow) |> ignore
    y += 34.0
  }
  let size = if b.w < 520.0 { 42.0 } else if b.w < 900.0 { 56.0 } else { 74.0 }
  let dfont = serif(size)
  let dlh = size * 1.02
  let d1 = pg_pick(mast.d1, zh)
  if d1 != "" {
    for line in wrap_text(ui, d1, dfont, left_w) {
      pg_text(b, b.x0, y, line, dfont, look.ink)
      y += dlh
    }
  }
  let d2 = pg_pick(mast.d2, zh)
  if d2 != "" {
    for line in wrap_text(ui, d2, dfont, left_w) {
      pg_text(b, b.x0, y, line, dfont, look.accent)
      y += dlh
    }
  }
  y += 12.0
  let lede = pg_pick(mast.lede, zh)
  if lede != "" {
    let lede_w = if mob { b.wrap } else { 560.0 }
    y = pg_wrap_doc(
      ui,
      b,
      b.x0,
      y,
      lede_w,
      lede,
      sans(if mob { 14.5 } else { 15.5 }),
      look.muted,
      if mob {
        23.0
      } else {
        24.5
      },
    )
    y += 10.0
  }
  // Action buttons.
  if mast.buttons.length() > 0 {
    let mut bx = b.x0
    let mut by = y + 8.0
    let row_h = 32.0
    for item in mast.buttons {
      let label = if zh { item.1 } else { item.0 }
      let kind = item.3
      let w = pg_button_width(ui, label, mono(9.8))
      if bx > b.x0 && bx + w > b.x0 + left_w {
        bx = b.x0
        by += row_h + 9.0
      }
      pg_add_button(ui, b, bx, by, label, kind, "nav\t" + item.2, 0.0) |> ignore
      bx += w + 9.0
    }
    y = by + row_h + 6.0
  }
  // Specification strip and chips.
  let specs_w = if mob { b.wrap } else { b.wrap * 0.36 }
  let sx = if mob { b.x0 } else { b.x0 + b.wrap * 0.64 }
  let sy = if mob { y + 18.0 } else { b.topbar + 56.0 }
  let mut right_end = sy
  if mast.specs.length() > 0 {
    let h = pg_add_specs(ui, b, sx, sy, specs_w, mast.specs)
    right_end = sy + h
  }
  if mast.chips.length() > 0 {
    let cy = right_end + 12.0
    let ch = pg_add_chips(ui, b, sx, cy, specs_w, mast.chips)
    right_end = cy + ch
  }
  if mob {
    right_end
  } else if right_end > y {
    right_end
  } else {
    y
  }
}

///|
fn pg_add_diagram(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  w : Double,
  kind : Int32,
) -> Unit {
  let look = b.look
  let stroke = look.rule
  let strong = if look.dark {
    fade(look.ink, 0.55)
  } else {
    fade(look.ink, 0.48)
  }
  let f = mono(7.2)
  if kind == 0 {
    let bw = (w - 28.0) / 3.0
    let labels : Array[String] = [
      pg_choose(b, "STATE", "状态"),
      pg_choose(b, "FRAME", "帧"),
      pg_choose(b, "SHAPES", "形状"),
    ]
    for i in 0..<3 {
      let r = rect_of(x + i.to_double() * (bw + 14.0), y + 4.0, bw, 26.0)
      pg_box(
        b,
        r,
        @paint.clear,
        if i == 2 {
          look.accent
        } else {
          strong
        },
        1.0,
        1.0,
        -1,
        @paint.clear,
      )
      let lw = text_width(ui, labels[i], f)
      pg_text(
        b,
        r.min.x + (bw - lw) / 2.0,
        r.min.y + 8.0,
        labels[i],
        f,
        if i == 2 {
          look.accent
        } else {
          look.ink
        },
      )
      if i < 2 {
        let ax = r.max.x + 2.0
        let ay = r.min.y + 13.0
        pg_line(b, ax, ay, ax + 8.0, ay, strong, 1.0)
        pg_line(b, ax + 5.0, ay - 3.0, ax + 8.0, ay, strong, 1.0)
        pg_line(b, ax + 5.0, ay + 3.0, ax + 8.0, ay, strong, 1.0)
      }
    }
    pg_line(b, x, y + 46.0, x + w, y + 46.0, stroke, 1.0)
    let cap = pg_choose(
      b, "INPUT EVENTS FOLD ONCE PER FRAME", "输入事件每帧折叠一次",
    )
    pg_tracked(b, x, y + 54.0, cap, mono(7.0), look.muted, 0.5)
  } else if kind == 1 {
    let bw = (w - 16.0) / 2.0
    let labels : Array[String] = [
      pg_choose(b, "CALLS", "调用"),
      pg_choose(b, "VIEW TREE", "VIEW 树"),
    ]
    let cx = x + w / 2.0
    pg_line(b, cx, y + 2.0, cx, y + 12.0, strong, 1.0)
    pg_line(b, x + bw / 2.0, y + 12.0, cx, y + 12.0, strong, 1.0)
    pg_line(b, cx, y + 12.0, x + bw + 16.0 + bw / 2.0, y + 12.0, strong, 1.0)
    pg_line(b, x + bw / 2.0, y + 12.0, x + bw / 2.0, y + 22.0, strong, 1.0)
    pg_line(
      b,
      x + bw + 16.0 + bw / 2.0,
      y + 12.0,
      x + bw + 16.0 + bw / 2.0,
      y + 22.0,
      strong,
      1.0,
    )
    for i in 0..<2 {
      let r = rect_of(x + i.to_double() * (bw + 16.0), y + 22.0, bw, 26.0)
      pg_box(
        b,
        r,
        @paint.clear,
        if i == 0 {
          look.accent
        } else {
          strong
        },
        1.0,
        1.0,
        -1,
        @paint.clear,
      )
      let lw = text_width(ui, labels[i], f)
      pg_text(
        b,
        r.min.x + (bw - lw) / 2.0,
        r.min.y + 8.0,
        labels[i],
        f,
        if i == 0 {
          look.accent
        } else {
          look.ink
        },
      )
    }
    let cap = pg_choose(b, "SAME SHAPES", "相同形状")
    let cw = tracked_width(ui, cap, mono(7.0), 0.5)
    pg_tracked(b, x + (w - cw) / 2.0, y + 56.0, cap, mono(7.0), look.muted, 0.5)
  } else {
    let mid_w = w * 0.26
    let side_w = w * 0.24
    let my = y + 24.0
    let center = rect_of(x + (w - mid_w) / 2.0, my, mid_w, 24.0)
    pg_box(b, center, @paint.clear, look.accent, 1.0, 1.0, -1, @paint.clear)
    let lbl = pg_choose(b, "FRAME", "帧")
    let lw = text_width(ui, lbl, f)
    pg_text(
      b,
      center.min.x + (mid_w - lw) / 2.0,
      center.min.y + 7.0,
      lbl,
      f,
      look.accent,
    )
    let names : Array[String] = [
      "CANVAS",
      pg_choose(b, "HTML", "HTML"),
      pg_choose(b, "WINDOW", "窗口"),
      pg_choose(b, "BUFFER", "缓冲"),
    ]
    let spots : Array[(Double, Double)] = [
      (x, my),
      (x + w - side_w, my),
      (center.min.x, y + 2.0),
      (center.min.x, y + 50.0),
    ]
    for i in 0..<4 {
      let r = rect_of(spots[i].0, spots[i].1, side_w, 20.0)
      pg_box(b, r, @paint.clear, strong, 1.0, 1.0, -1, @paint.clear)
      let tw = text_width(ui, names[i], f)
      pg_text(
        b,
        r.min.x + (side_w - tw) / 2.0,
        r.min.y + 6.0,
        names[i],
        f,
        look.ink,
      )
    }
    pg_line(b, x + side_w, my + 10.0, center.min.x, my + 10.0, strong, 1.0)
    pg_line(b, center.max.x, my + 10.0, x + w - side_w, my + 10.0, strong, 1.0)
    pg_line(
      b,
      center.min.x + mid_w / 2.0,
      y + 22.0,
      center.min.x + mid_w / 2.0,
      y + 14.0,
      strong,
      1.0,
    )
    pg_line(
      b,
      center.min.x + mid_w / 2.0,
      center.max.y,
      center.min.x + mid_w / 2.0,
      y + 50.0,
      strong,
      1.0,
    )
  }
}

///|
fn pg_plate_header(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  cw : Double,
  num : String,
  tone : String,
  meta : String,
) -> Unit {
  let look = b.look
  let header_h = 27.0
  pg_box(
    b,
    rect_of(x + 1.0, y + 1.0, cw - 2.0, header_h - 1.0),
    if look.dark {
      @paint.Color::rgb(29, 35, 35)
    } else {
      @paint.Color::rgb(241, 236, 224)
    },
    @paint.clear,
    0.0,
    1.5,
    -1,
    @paint.clear,
  )
  pg_line(b, x, y + header_h, x + cw, y + header_h, look.rule, 1.0)
  let nw = 32.0
  pg_box(
    b,
    rect_of(x + 1.0, y + 1.0, nw, header_h - 1.0),
    look.accent,
    @paint.clear,
    0.0,
    0.0,
    -1,
    @paint.clear,
  )
  let nlab_w = text_width(ui, num, mono(9.6))
  pg_text(b, x + 1.0 + (nw - nlab_w) / 2.0, y + 8.0, num, mono(9.6), look.bg)
  pg_tracked(b, x + nw + 10.0, y + 8.5, tone, mono(9.4), look.ink, 0.9)
  if meta != "" {
    let mw = tracked_width(ui, meta, mono(8.6), 0.8)
    pg_tracked(b, x + cw - mw - 10.0, y + 8.5, meta, mono(8.6), look.muted, 0.8)
  }
}

///|
fn pg_card_shell(b : PgBuilder, rect : @emath.Rect, hit : Int32) -> Unit {
  let look = b.look
  pg_box(
    b,
    rect.translate({ x: 3.0, y: 3.0, }),
    look.shadow,
    @paint.clear,
    0.0,
    2.0,
    -1,
    @paint.clear,
  )
  pg_box(b, rect, look.panel, look.rule, 1.0, 2.0, hit, look.accent)
}

///|
fn pg_feature_card_height(
  ui : @ctx.Ui,
  b : PgBuilder,
  feat : HomeFeat,
  cw : Double,
) -> Double {
  let zh = b.zh
  let inner = cw - 28.0
  let title_lines = wrap_text(ui, pg_pick(feat.title, zh), serif(25.0), inner)
  let body_lines = wrap_text(ui, pg_pick(feat.body, zh), sans(12.7), inner)
  27.0 +
  14.0 +
  title_lines.length().to_double() * 29.0 +
  8.0 +
  body_lines.length().to_double() * 18.8 +
  10.0 +
  72.0 +
  12.0 +
  20.0 +
  12.0
}

///|
fn pg_add_feature_card(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  cw : Double,
  ch : Double,
  feat : HomeFeat,
) -> Unit {
  let look = b.look
  let zh = b.zh
  let rect = rect_of(x, y, cw, ch)
  pg_card_shell(b, rect, -1)
  pg_plate_header(ui, b, x, y, cw, feat.num, pg_pick(feat.tone, zh), feat.meta)
  let inner = cw - 28.0
  let mut cy = y + 27.0 + 14.0
  for line in wrap_text(ui, pg_pick(feat.title, zh), serif(25.0), inner) {
    pg_text(b, x + 14.0, cy, line, serif(25.0), look.ink)
    cy += 29.0
  }
  cy += 6.0
  for line in wrap_text(ui, pg_pick(feat.body, zh), sans(12.7), inner) {
    pg_text(b, x + 14.0, cy, line, sans(12.7), look.muted)
    cy += 18.8
  }
  cy += 8.0
  pg_add_diagram(ui, b, x + 14.0, cy, inner, feat.diagram)
  // Link pinned to the bottom edge.
  let link = "nav\t" + feat.href
  let label = pg_pick(feat.more, zh)
  let ly = y + ch - 32.0
  pg_add_link(ui, b, x + 14.0, ly, label, mono(9.8), link, look.accent)
  |> ignore
}

///|
fn pg_split_card_height(
  ui : @ctx.Ui,
  b : PgBuilder,
  split : HomeSplit,
  cw : Double,
) -> Double {
  let zh = b.zh
  let inner = cw - 28.0
  let title_lines = wrap_text(ui, pg_pick(split.title, zh), serif(25.0), inner)
  let body_lines = wrap_text(ui, pg_pick(split.body, zh), sans(12.7), inner)
  let code_font = mono(10.6)
  let code_lines = pg_wrap_code(ui, split.code, code_font, inner - 18.0)
  let code_h = 12.0 + 12.0 + code_lines.length().to_double() * 15.6
  27.0 +
  14.0 +
  title_lines.length().to_double() * 29.0 +
  8.0 +
  body_lines.length().to_double() * 18.8 +
  12.0 +
  code_h +
  14.0
}

///|
fn pg_add_split_card(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  cw : Double,
  ch : Double,
  split : HomeSplit,
) -> Unit {
  let look = b.look
  let zh = b.zh
  pg_card_shell(b, rect_of(x, y, cw, ch), -1)
  pg_plate_header(
    ui,
    b,
    x,
    y,
    cw,
    split.num,
    pg_pick(split.tone, zh),
    split.meta,
  )
  let inner = cw - 28.0
  let mut cy = y + 27.0 + 14.0
  for line in wrap_text(ui, pg_pick(split.title, zh), serif(25.0), inner) {
    pg_text(b, x + 14.0, cy, line, serif(25.0), look.ink)
    cy += 29.0
  }
  cy += 6.0
  for line in wrap_text(ui, pg_pick(split.body, zh), sans(12.7), inner) {
    pg_text(b, x + 14.0, cy, line, sans(12.7), look.muted)
    cy += 18.8
  }
  cy += 12.0
  // Compact code inset (no file header; keeps the card compact).
  let code_font = mono(10.6)
  let lines = pg_wrap_code(ui, split.code, code_font, inner - 18.0)
  let code_h = 12.0 + 12.0 + lines.length().to_double() * 15.6
  pg_box(
    b,
    rect_of(x + 14.0, cy, inner, code_h),
    look.inset,
    look.rule,
    1.0,
    2.0,
    -1,
    @paint.clear,
  )
  let mut ly = cy + 12.0
  for line in lines {
    pg_emit_code_line(ui, b, x + 14.0 + 10.0, ly, line, code_font, look)
    ly += 15.6
  }
  ignore(ch)
}

///|
fn pg_exhibit_card_height(
  ui : @ctx.Ui,
  b : PgBuilder,
  ex : HomeEx,
  cw : Double,
) -> Double {
  let zh = b.zh
  let inner = cw - 28.0
  let title_lines = wrap_text(ui, pg_pick(ex.title, zh), serif(25.0), inner)
  let body_lines = wrap_text(ui, pg_pick(ex.body, zh), sans(12.7), inner)
  16.0 +
  22.0 +
  8.0 +
  title_lines.length().to_double() * 29.0 +
  6.0 +
  body_lines.length().to_double() * 18.8 +
  18.0
}

///|
fn pg_add_exhibit_card(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  y : Double,
  cw : Double,
  ch : Double,
  ex : HomeEx,
) -> Unit {
  let look = b.look
  let zh = b.zh
  let rect = rect_of(x, y, cw, ch)
  let hit = pg_new_hit(b, rect, "nav\t" + ex.href)
  pg_card_shell(b, rect, hit)
  pg_tracked(b, x + 14.0, y + 16.0, ex.idx, mono(8.8), look.accent, 1.0)
  let inner = cw - 28.0
  let mut cy = y + 40.0
  for line in wrap_text(ui, pg_pick(ex.title, zh), serif(25.0), inner) {
    pg_text_hit(b, hit, x + 14.0, cy, line, serif(25.0), look.ink, look.accent)
    cy += 29.0
  }
  cy += 4.0
  for line in wrap_text(ui, pg_pick(ex.body, zh), sans(12.7), inner) {
    pg_text_hit(b, hit, x + 14.0, cy, line, sans(12.7), look.muted, look.muted)
    cy += 18.8
  }
}

///|
fn pg_build_footer(
  ui : @ctx.Ui,
  b : PgBuilder,
  y : Double,
  version : String,
  packages : String,
  decls : String,
) -> Double {
  let look = b.look
  let zh = b.zh
  let mob = b.w < 760.0
  let mut fy = y + 70.0
  pg_line(b, b.x0, fy, b.x0 + b.wrap, fy, look.rule, 1.0)
  fy += if mob { 26.0 } else { 36.0 }
  let para = if zh {
    "面向 MoonBit 的即时模式图形界面：一帧就是一个状态函数，输出任意宿主都能绘制的形状。"
  } else {
    "Immediate-mode graphical interfaces for MoonBit: one frame is one function of state, drawn as shapes any host can carry."
  }
  let exhibits : Array[(String, String, String)] = [
    ("Home · operations desk", "主页 · 操作台", "nav\tindex.html"),
    ("Guide · build a frame", "指南 · 构建一帧", "nav\tguide.html"),
    ("API · every package", "API · 全部包", "nav\tapi.html"),
    (
      "Showcase · typewriter and lab", "展示 · 打字机与实验室", "nav\tshowcase.html",
    ),
  ]
  let repo : Array[(String, String, String)] = [
    (
      "GitHub · moonbitstack/moonegui", "GitHub · moonbitstack/moonegui", "url\thttps://github.com/moonbitstack/moonegui",
    ),
    (
      "mooncakes.io/docs/moonbitstack/moonegui", "mooncakes.io/docs/moonbitstack/moonegui",
      "url\thttps://mooncakes.io/docs/moonbitstack/moonegui",
    ),
    (
      "Apache-2.0", "Apache-2.0", "url\thttps://github.com/moonbitstack/moonegui/blob/master/LICENSE",
    ),
  ]
  let ex_head = if zh { "页面" } else { "EXHIBITS" }
  let repo_head = if zh { "仓库" } else { "REPOSITORY" }
  let stats = "MOONEGUI · V " +
    version +
    " · " +
    packages +
    " PKGS · " +
    decls +
    " DECLS"
  let site_url = "github.com/moonbitstack/moonegui"
  if !mob {
    let gap = @emath.clamp(b.w * 0.04, 20.0, 48.0)
    let usable = b.wrap - gap * 2.0
    let c1 = usable * 0.4375
    let c2 = usable * 0.25
    let c3 = usable - c1 - c2
    let x2 = b.x0 + c1 + gap
    let x3 = x2 + c2 + gap
    pg_mark(b, b.x0, fy, 34.0)
    let bx = b.x0 + 46.0
    pg_text(b, bx, fy + 2.0, "moonbitstack/moonegui", mono(11.0), look.ink)
    let pw = @emath.clamp(c1 - 46.0, 160.0, 292.0)
    pg_wrap_doc(ui, b, bx, fy + 24.0, pw, para, sans(12.6), look.muted, 18.5)
    |> ignore
    pg_add_footer_col(ui, b, x2, fy, c2, ex_head, exhibits)
    pg_add_footer_col(ui, b, x3, fy, c3, repo_head, repo)
    let rule_y = fy + 118.0
    pg_line(b, b.x0, rule_y, b.x0 + b.wrap, rule_y, look.rule, 1.0)
    pg_tracked(b, b.x0, rule_y + 14.0, stats, mono(9.2), look.muted, 0.7)
    let sf = mono(9.2)
    let sw = text_width(ui, site_url, sf)
    let hit = pg_new_hit(
      b,
      rect_of(b.x0 + b.wrap - sw - 4.0, rule_y + 10.0, sw + 8.0, 20.0),
      "url\thttps://github.com/moonbitstack/moonegui",
    )
    pg_text_hit(
      b,
      hit,
      b.x0 + b.wrap - sw,
      rule_y + 14.0,
      site_url,
      sf,
      look.muted,
      look.accent,
    )
    rule_y + 34.0
  } else {
    pg_mark(b, b.x0, fy, 30.0)
    let bx = b.x0 + 42.0
    pg_text(b, bx, fy + 1.0, "moonbitstack/moonegui", mono(11.0), look.ink)
    let py = pg_wrap_doc(
      ui,
      b,
      bx,
      fy + 21.0,
      b.wrap - 42.0,
      para,
      sans(12.6),
      look.muted,
      18.5,
    )
    let mut cy = if py + 8.0 > fy + 30.0 { py + 8.0 } else { fy + 42.0 }
    pg_add_footer_col(ui, b, b.x0, cy, b.wrap, ex_head, exhibits)
    cy += 24.0 + 22.0 * 4.0 + 16.0
    pg_add_footer_col(ui, b, b.x0, cy, b.wrap, repo_head, repo)
    cy += 24.0 + 22.0 * 3.0 + 26.0
    pg_line(b, b.x0, cy, b.x0 + b.wrap, cy, look.rule, 1.0)
    cy += 12.0
    pg_tracked(b, b.x0, cy, stats, mono(8.8), look.muted, 0.55)
    cy += 20.0
    let sf = mono(9.2)
    let hit = pg_new_hit(
      b,
      rect_of(b.x0 - 4.0, cy - 4.0, b.wrap + 8.0, 22.0),
      "url\thttps://github.com/moonbitstack/moonegui",
    )
    pg_text_hit(b, hit, b.x0, cy, site_url, sf, look.ink, look.accent)
    cy + 24.0
  }
}

///|
fn pg_add_footer_col(
  ui : @ctx.Ui,
  b : PgBuilder,
  x : Double,
  top : Double,
  col_w : Double,
  heading : String,
  items : Array[(String, String, String)],
) -> Unit {
  let look = b.look
  let zh = b.zh
  pg_tracked(b, x, top, heading, mono(9.0), look.muted, 1.05)
  let font = mono(10.8)
  let mut y = top + 24.0
  for i, item in items {
    let label = if zh { item.1 } else { item.0 }
    let shown = @text.elide(ui.ctx().backend(), label, font, col_w - 4.0)
    let idx = pg_new_hit(b, rect_of(x - 4.0, y - 4.0, col_w, 20.0), item.2)
    pg_text_hit(b, idx, x, y, shown, font, look.ink, look.accent)
    if shown != label {
      ignore(i)
    }
    y += 22.0
  }
}

///|
fn pg_build_home(
  ui : @ctx.Ui,
  data : HomeData,
  w : Double,
  h : Double,
  look : Look,
  zh : Bool,
  topbar : Double,
  version : String,
  packages : String,
  decls : String,
) -> PgLayout {
  let b = PgBuilder::new(w, h, look, zh, topbar)
  let mob = b.w < 960.0
  let mut y = 0.0
  if !mob {
    // Self-hosted interactive masthead: headline & CTAs on the left, live
    // interactive moonegui widget/BI studio on the right above the fold.
    let left_w = b.wrap * 0.49
    let rx = b.x0 + b.wrap * 0.52
    let rw = b.wrap * 0.48
    let mut ly = b.topbar + 42.0
    let eyebrow = pg_pick(data.mast.eyebrow, zh)
    if eyebrow != "" {
      pg_add_eyebrow(ui, b, b.x0, ly, eyebrow) |> ignore
      ly += 30.0
    }
    let size = if b.w < 1120.0 { 54.0 } else { 66.0 }
    let dfont = serif(size)
    let dlh = size * 1.02
    let d1 = pg_pick(data.mast.d1, zh)
    if d1 != "" {
      for line in wrap_text(ui, d1, dfont, left_w) {
        pg_text(b, b.x0, ly, line, dfont, look.ink)
        ly += dlh
      }
    }
    let d2 = pg_pick(data.mast.d2, zh)
    if d2 != "" {
      for line in wrap_text(ui, d2, dfont, left_w) {
        pg_text(b, b.x0, ly, line, dfont, look.accent)
        ly += dlh
      }
    }
    ly += 10.0
    let lede = pg_pick(data.mast.lede, zh)
    if lede != "" {
      ly = pg_wrap_doc(
        ui,
        b,
        b.x0,
        ly,
        left_w,
        lede,
        sans(14.8),
        look.muted,
        23.0,
      )
      ly += 10.0
    }
    if data.mast.buttons.length() > 0 {
      let mut bx = b.x0
      let mut by = ly + 6.0
      let row_h = 32.0
      for item in data.mast.buttons {
        let label = if zh { item.1 } else { item.0 }
        let kind = item.3
        let bw = pg_button_width(ui, label, mono(9.8))
        if bx > b.x0 && bx + bw > b.x0 + left_w {
          bx = b.x0
          by += row_h + 9.0
        }
        pg_add_button(ui, b, bx, by, label, kind, "nav\t" + item.2, 0.0)
        |> ignore
        bx += bw + 9.0
      }
      ly = by + row_h + 14.0
    }
    if data.mast.specs.length() > 0 {
      let sh = pg_add_specs(ui, b, b.x0, ly, left_w, data.mast.specs)
      ly += sh + 10.0
    }
    let hero_slot_h = 340.0
    let hero_slot_y = b.topbar + 36.0
    pg_slot(b, HeroLive, rect_of(rx, hero_slot_y, rw, hero_slot_h))
    let mut ry = hero_slot_y + hero_slot_h + 14.0
    if data.mast.chips.length() > 0 {
      ry += pg_add_chips(ui, b, rx, ry, rw, data.mast.chips)
    }
    y = if ly > ry { ly } else { ry }
  } else {
    y = pg_add_masthead(ui, b, data.mast)
    y += 18.0
    pg_slot(b, HeroLive, rect_of(b.x0, y, b.wrap, 356.0))
    y += 366.0
  }
  // Live operations desk band.
  y += if b.w < 760.0 { 32.0 } else { 46.0 }
  let cap_left = if zh {
    "实时引擎 · 这块画布运行着真实的帧循环"
  } else {
    "Live engine · this canvas runs a real frame loop"
  }
  pg_dot(b, b.x0 + 5.0, y + 6.0, 3.2, look.accent)
  pg_tracked(b, b.x0 + 16.0, y, cap_left, mono(8.8), look.muted, 0.9)
  let cap_right = "SCENE 01 / OPERATIONS DESK"
  let crw = tracked_width(ui, cap_right, mono(8.8), 0.9)
  let cap_right2 = "SCENE 01 / OPERATIONS DESK"
  if b.wrap > 520.0 {
    pg_tracked(
      b,
      b.x0 + b.wrap - crw,
      y,
      cap_right2,
      mono(8.8),
      look.muted,
      0.9,
    )
  }
  y += 22.0
  let slot_h = if b.wrap < 720.0 { 1520.0 } else { 780.0 }
  pg_slot(b, HomeDesk, rect_of(b.x0, y, b.wrap, slot_h))
  y += slot_h + 12.0
  // Interaction hints.
  let hints_zh : Array[(String, String)] = [
    ("鼠标", "拖动滑块、拨动开关、点击打字机键位。"),
    (
      "键盘", "点一下画布，然后在姓名字段输入或让纸面出字。",
    ),
  ]
  let hints_en : Array[(String, String)] = [
    ("POINTER", "drag the slider, flip switches, click the typewriter keys."),
    (
      "KEYS", "click the surface, then type into the name field or strike the paper.",
    ),
  ]
  let hints = if zh { hints_zh } else { hints_en }
  for i, hint in hints {
    let hx = b.x0 +
      (if b.w < 760.0 { 0.0 } else { i.to_double() * b.wrap / 2.0 })
    let width = if b.w < 760.0 { b.wrap } else { b.wrap / 2.0 - 20.0 }
    pg_tracked(b, hx, y, hint.0, mono(8.4), look.accent, 0.8)
    let tw = tracked_width(ui, hint.0, mono(8.4), 0.8)
    let lines = wrap_text(ui, hint.1, sans(11.6), width - tw - 10.0)
    if lines.length() > 1 && b.w < 760.0 {
      y += 16.0
      y = pg_wrap_doc(ui, b, hx, y, width, hint.1, sans(11.6), look.muted, 17.0)
    } else {
      pg_text(b, hx + tw + 8.0, y - 0.5, hint.1, sans(11.6), look.muted)
      if b.w < 760.0 {
        y += 20.0
      }
    }
    if b.w < 760.0 && i == 0 {
      y += 6.0
    }
  }
  if b.w >= 760.0 {
    y += 18.0
  }
  // Multi-device interactive hardware bay (PS2 + Phone + Tablet + Desktop).
  y += if b.w < 760.0 { 32.0 } else { 48.0 }
  let bay_left = if zh {
    "多设备交互台 · 同一状态实时同步至 PS2 / 手机 / 平板 / 电脑"
  } else {
    "Multi-device bay · one live state across PS2, phone, tablet and desktop"
  }
  pg_dot(b, b.x0 + 5.0, y + 6.0, 3.2, look.teal)
  pg_tracked(b, b.x0 + 16.0, y, bay_left, mono(8.8), look.muted, 0.9)
  let bay_right = "SCENE 02 / HARDWARE BAY"
  let brw = tracked_width(ui, bay_right, mono(8.8), 0.9)
  if b.wrap > 540.0 {
    pg_tracked(b, b.x0 + b.wrap - brw, y, bay_right, mono(8.8), look.muted, 0.9)
  }
  y += 22.0
  let bay_h = if b.wrap < 640.0 {
    1260.0
  } else if b.wrap < 900.0 {
    880.0
  } else {
    430.0
  }
  pg_slot(b, DeviceBay, rect_of(b.x0, y, b.wrap, bay_h))
  y += bay_h + 12.0
  // Features header.
  y += if b.w < 760.0 { 40.0 } else { 64.0 }
  let fk = data.fhead
  let mut ftitle = ("", "")
  let mut fdesc = ("", "")
  for item in fk {
    if item.0 == "K" {
      pg_add_eyebrow(ui, b, b.x0, y, pg_pick((item.1, item.2), zh)) |> ignore
    } else if item.0 == "T" {
      ftitle = (item.1, item.2)
    } else if item.0 == "P" {
      fdesc = (item.1, item.2)
    }
  }
  y += 26.0
  let title_font = serif(if b.w < 760.0 { 30.0 } else { 42.0 })
  let th_lh = if b.w < 760.0 { 35.0 } else { 46.0 }
  if b.w >= 900.0 {
    let lw = b.wrap * 0.52
    let lines = wrap_text(ui, pg_pick(ftitle, zh), title_font, lw)
    let mut ty = y
    for line in lines {
      pg_text(b, b.x0, ty, line, title_font, look.ink)
      ty += th_lh
    }
    let dy = pg_wrap_doc(
      ui,
      b,
      b.x0 + b.wrap * 0.56,
      y + 4.0,
      b.wrap * 0.44,
      pg_pick(fdesc, zh),
      sans(13.4),
      look.muted,
      21.0,
    )
    y = if ty > dy { ty } else { dy }
  } else {
    let lines = wrap_text(ui, pg_pick(ftitle, zh), title_font, b.wrap)
    for line in lines {
      pg_text(b, b.x0, y, line, title_font, look.ink)
      y += th_lh
    }
    y += 6.0
    y = pg_wrap_doc(
      ui,
      b,
      b.x0,
      y,
      b.wrap,
      pg_pick(fdesc, zh),
      sans(13.4),
      look.muted,
      21.0,
    )
  }
  y += if b.w < 760.0 { 22.0 } else { 30.0 }
  // Feature cards.
  let cols = if b.wrap >= 900.0 { 3 } else { 1 }
  let gap = 14.0
  let cw = if cols == 1 {
    b.wrap
  } else {
    (b.wrap - gap * (cols - 1).to_double()) / cols.to_double()
  }
  let mut ch = 0.0
  for feat in data.features {
    let hh = pg_feature_card_height(ui, b, feat, cw)
    if hh > ch {
      ch = hh
    }
  }
  let mut idx = 0
  for feat in data.features {
    let row = idx / cols
    let col = idx % cols
    pg_add_feature_card(
      ui,
      b,
      b.x0 + col.to_double() * (cw + gap),
      y + row.to_double() * (ch + gap),
      cw,
      ch,
      feat,
    )
    idx += 1
  }
  let rows = (data.features.length() + cols - 1) / cols
  if rows > 0 {
    y += rows.to_double() * ch + (rows - 1).to_double() * gap
  }
  // Split cards: calls vs tree.
  y += if b.w < 760.0 { 22.0 } else { 28.0 }
  let scols = if b.wrap >= 860.0 { 2 } else { 1 }
  let scw = if scols == 1 { b.wrap } else { (b.wrap - gap) / 2.0 }
  let mut sh = 0.0
  for sp in data.splits {
    let hh = pg_split_card_height(ui, b, sp, scw)
    if hh > sh {
      sh = hh
    }
  }
  let mut sidx = 0
  for sp in data.splits {
    let row = sidx / scols
    let col = sidx % scols
    pg_add_split_card(
      ui,
      b,
      b.x0 + col.to_double() * (scw + gap),
      y + row.to_double() * (sh + gap),
      scw,
      sh,
      sp,
    )
    sidx += 1
  }
  let srows = (data.splits.length() + scols - 1) / scols
  if srows > 0 {
    y += srows.to_double() * sh + (srows - 1).to_double() * gap
  }
  // Exhibits strip.
  y += if b.w < 760.0 { 22.0 } else { 28.0 }
  let ecols = if b.wrap >= 900.0 { 3 } else { 1 }
  let ecw = if ecols == 1 {
    b.wrap
  } else {
    (b.wrap - gap * (ecols - 1).to_double()) / ecols.to_double()
  }
  let mut eh = 0.0
  for ex in data.exhibits {
    let hh = pg_exhibit_card_height(ui, b, ex, ecw)
    if hh > eh {
      eh = hh
    }
  }
  let mut eidx = 0
  for ex in data.exhibits {
    let row = eidx / ecols
    let col = eidx % ecols
    pg_add_exhibit_card(
      ui,
      b,
      b.x0 + col.to_double() * (ecw + gap),
      y + row.to_double() * (eh + gap),
      ecw,
      eh,
      ex,
    )
    eidx += 1
  }
  let erows = (data.exhibits.length() + ecols - 1) / ecols
  if erows > 0 {
    y += erows.to_double() * eh + (erows - 1).to_double() * gap
  }
  let end = pg_build_footer(ui, b, y, version, packages, decls)
  pg_finish(b, end)
}

///|
fn pg_build_guide(
  ui : @ctx.Ui,
  data : GuideData,
  w : Double,
  h : Double,
  look : Look,
  zh : Bool,
  topbar : Double,
  version : String,
  packages : String,
  decls : String,
) -> PgLayout {
  let b = PgBuilder::new(w, h, look, zh, topbar)
  let mut y = pg_add_masthead(ui, b, data.mast)
  y += if b.w < 760.0 { 26.0 } else { 36.0 }
  // Contents strip.
  let cw = if b.wrap < 900.0 { b.wrap } else { 900.0 }
  let cx = b.x0 + (b.wrap - cw) / 2.0
  pg_tracked(
    b,
    cx,
    y,
    if zh {
      "目录"
    } else {
      "CONTENTS"
    },
    mono(9.0),
    look.muted,
    1.1,
  )
  let steps_label = "06 STEPS"
  pg_tracked(
    b,
    cx + cw - tracked_width(ui, steps_label, mono(8.8), 1.0),
    y,
    steps_label,
    mono(8.8),
    look.muted,
    1.0,
  )
  y += 20.0
  let tcols = if cw >= 640.0 { 3 } else { 2 }
  let tgap = 6.0
  let tcell_w = (cw - tgap * (tcols - 1).to_double()) / tcols.to_double()
  let tcell_h = 40.0
  let mut ti = 0
  for step in data.steps {
    let row = ti / tcols
    let col = ti % tcols
    let r = rect_of(
      cx + col.to_double() * (tcell_w + tgap),
      y + row.to_double() * (tcell_h + tgap),
      tcell_w,
      tcell_h,
    )
    let hit = pg_new_hit(b, r, "jump\t" + step.id)
    pg_box(b, r, look.panel, look.rule, 1.0, 2.0, hit, look.accent)
    pg_text_hit(
      b,
      hit,
      r.min.x + 10.0,
      r.min.y + 13.0,
      step.num,
      mono(9.2),
      look.accent,
      look.accent,
    )
    let title = pg_pick(step.title, zh)
    let shown = @text.elide(
      ui.ctx().backend(),
      title,
      sans(12.2),
      tcell_w - 44.0,
    )
    pg_text_hit(
      b,
      hit,
      r.min.x + 32.0,
      r.min.y + 11.0,
      shown,
      sans(12.2),
      look.ink,
      look.accent,
    )
    ti += 1
  }
  let trows = (data.steps.length() + tcols - 1) / tcols
  if trows > 0 {
    y += trows.to_double() * tcell_h + (trows - 1).to_double() * tgap
  }
  y += if b.w < 760.0 { 26.0 } else { 38.0 }
  // Steps.
  let step_w = if b.wrap < 900.0 { b.wrap } else { 900.0 }
  let sx = b.x0 + (b.wrap - step_w) / 2.0
  let mut first = true
  for step in data.steps {
    if !first {
      pg_line(b, sx, y, sx + step_w, y, look.rule, 1.0)
      y += 28.0
    }
    first = false
    y += 8.0
    pg_anchor(b, step.id, y)
    // Kicker badge and rule.
    let nw = 26.0
    pg_box(
      b,
      rect_of(sx, y, nw, 20.0),
      look.accent,
      @paint.clear,
      0.0,
      2.0,
      -1,
      @paint.clear,
    )
    let nlc = text_width(ui, step.num, mono(9.2))
    pg_text(
      b,
      sx + (nw - nlc) / 2.0,
      y + 5.0,
      step.num,
      mono(9.2),
      accent_ink(look),
    )
    let kx = sx + nw + 10.0
    let kw = tracked_width(ui, step.kicker, mono(9.2), 1.1)
    pg_tracked(b, kx, y + 5.0, step.kicker, mono(9.2), look.muted, 1.1)
    pg_line(b, kx + kw + 12.0, y + 10.0, sx + step_w, y + 10.0, look.rule, 1.0)
    y += 30.0
    let tfont = serif(if b.w < 760.0 { 28.0 } else { 36.0 })
    let tlh = if b.w < 760.0 { 32.0 } else { 40.0 }
    for line in wrap_text(ui, pg_pick(step.title, zh), tfont, step_w) {
      pg_text(b, sx, y, line, tfont, look.ink)
      y += tlh
    }
    y += 8.0
    for block in step.blocks {
      match block {
        GPara(en~, zh~) => {
          y = pg_wrap_doc(
            ui,
            b,
            sx,
            y,
            step_w,
            pg_pick((en, zh), b.zh),
            sans(14.4),
            look.ink,
            23.0,
          )
          y += 14.0
        }
        GCode(lang~, file~, copy~, code~) => {
          y = pg_add_code(ui, b, sx, y, step_w, lang, file, code, copy, false)
          y += 12.0
        }
        GOutLabel(en~, zh~) =>
          y = pg_add_output_label(ui, b, sx, y + 2.0, en, zh) + 2.0
        GOutput(code~) => {
          y = pg_add_code(ui, b, sx, y, step_w, "", "", code, false, true)
          y += 14.0
        }
        GNote(label_en~, label_zh~, body_en~, body_zh~) => {
          y = pg_add_note(
            ui,
            b,
            sx,
            y,
            step_w,
            pg_pick((label_en, label_zh), b.zh),
            pg_pick((body_en, body_zh), b.zh),
          )
          y += 14.0
        }
        GLink(href~, en~, zh~) => {
          let label = pg_pick((en, zh), b.zh) + " →"
          let bw = pg_button_width(ui, label, mono(9.8))
          pg_add_button(ui, b, sx, y, label, 2, "nav\t" + href, 0.0) |> ignore
          ignore(bw)
          y += 32.0 + 10.0
        }
      }
    }
    y += 26.0
  }
  let end = pg_build_footer(ui, b, y, version, packages, decls)
  pg_finish(b, end)
}

///|
fn pg_build_showcase(
  ui : @ctx.Ui,
  data : ShowcaseData,
  w : Double,
  h : Double,
  look : Look,
  zh : Bool,
  topbar : Double,
  version : String,
  packages : String,
  decls : String,
) -> PgLayout {
  let b = PgBuilder::new(w, h, look, zh, topbar)
  let mut y = pg_add_masthead(ui, b, data.mast)
  // Interactive multi-device hardware bay above the three exhibits.
  y += if b.w < 760.0 { 26.0 } else { 42.0 }
  let bay_cap = if zh {
    "硬件联动台 · 点击 PS2 台面接管方向键与动作键，或拖动手机/平板/电脑同步控件"
  } else {
    "Hardware bay · click the PS2 deck for keyboard control or drive the synced phone, tablet and desktop"
  }
  pg_dot(b, b.x0 + 5.0, y + 6.0, 3.2, look.teal)
  pg_tracked(b, b.x0 + 16.0, y, bay_cap, mono(8.8), look.muted, 0.9)
  y += 22.0
  let bay_h = if b.wrap < 640.0 {
    1260.0
  } else if b.wrap < 900.0 {
    880.0
  } else {
    430.0
  }
  pg_slot(b, DeviceBay, rect_of(b.x0, y, b.wrap, bay_h))
  y += bay_h + 14.0
  let mut first = true
  for ex in data.exhibits {
    y += if first { if b.w < 760.0 { 26.0 } else { 48.0 } } else { 30.0 }
    first = false
    pg_anchor(b, ex.id, y - 8.0)
    let mob = b.wrap < 900.0
    let mut left_end = y
    let mut right_end = y
    if !mob {
      let lw = b.wrap * 0.42
      let rx = b.x0 + b.wrap * 0.47
      let rw = b.wrap * 0.53
      pg_tracked(b, b.x0, y, ex.eyebrow, mono(9.2), look.accent, 1.1)
      let mut ly = y + 20.0
      let tfont = serif(36.0)
      for line in wrap_text(ui, pg_pick(ex.title, zh), tfont, lw) {
        pg_text(b, b.x0, ly, line, tfont, look.ink)
        ly += 40.0
      }
      ly += 4.0
      let chs = pg_add_chips(ui, b, b.x0, ly, lw, ex.chips)
      left_end = ly + chs
      let mut ry = y + 4.0
      ry = pg_wrap_doc(
        ui,
        b,
        rx,
        ry,
        rw,
        pg_pick(ex.p1, zh),
        sans(13.2),
        look.muted,
        21.0,
      )
      ry += 10.0
      ry = pg_wrap_doc(
        ui,
        b,
        rx,
        ry,
        rw,
        pg_pick(ex.p2, zh),
        sans(13.2),
        look.muted,
        21.0,
      )
      right_end = ry
    } else {
      pg_tracked(b, b.x0, y, ex.eyebrow, mono(9.0), look.accent, 1.0)
      let mut ly = y + 18.0
      let tfont = serif(if b.w < 520.0 { 30.0 } else { 36.0 })
      let tlh = if b.w < 520.0 { 34.0 } else { 40.0 }
      for line in wrap_text(ui, pg_pick(ex.title, zh), tfont, b.wrap) {
        pg_text(b, b.x0, ly, line, tfont, look.ink)
        ly += tlh
      }
      ly += 4.0
      let chs = pg_add_chips(ui, b, b.x0, ly, b.wrap, ex.chips)
      ly += chs + 14.0
      ly = pg_wrap_doc(
        ui,
        b,
        b.x0,
        ly,
        b.wrap,
        pg_pick(ex.p1, zh),
        sans(13.2),
        look.muted,
        21.0,
      )
      ly += 10.0
      ly = pg_wrap_doc(
        ui,
        b,
        b.x0,
        ly,
        b.wrap,
        pg_pick(ex.p2, zh),
        sans(13.2),
        look.muted,
        21.0,
      )
      left_end = ly
      right_end = ly
    }
    y = if left_end > right_end { left_end } else { right_end }
    y += 16.0
    let slot_h = if ex.id == "typewriter" {
      if b.wrap < 720.0 {
        760.0
      } else {
        640.0
      }
    } else if ex.id == "wall" {
      if b.wrap < 720.0 {
        840.0
      } else {
        780.0
      }
    } else if b.wrap < 760.0 {
      1060.0
    } else {
      540.0
    }
    let kind = if ex.id == "typewriter" {
      PgSlot::TypewriterDesk
    } else if ex.id == "wall" {
      PgSlot::WidgetWall
    } else {
      PgSlot::SourceLab
    }
    pg_slot(b, kind, rect_of(b.x0, y, b.wrap, slot_h))
    y += slot_h
  }
  let end = pg_build_footer(ui, b, y, version, packages, decls)
  pg_finish(b, end)
}

///|
fn pg_match_query(sig : String, doc : String, q : String) -> Bool {
  if q == "" {
    return true
  }
  let lsq = sig.to_lower()
  let ldoc = doc.to_lower()
  lsq.contains(q) || ldoc.contains(q)
}

///|
fn pg_build_api(
  ui : @ctx.Ui,
  data : ApiData,
  query : String,
  w : Double,
  h : Double,
  look : Look,
  zh : Bool,
  topbar : Double,
  version : String,
  packages : String,
  decls : String,
) -> PgLayout {
  let b = PgBuilder::new(w, h, look, zh, topbar)
  let mut y = pg_add_masthead(ui, b, data.mast)
  y += if b.w < 760.0 { 24.0 } else { 34.0 }
  if !data.loaded {
    let msg = if zh {
      "正在加载 API 数据…"
    } else {
      "Loading the generated API data…"
    }
    pg_text(b, b.x0, y + 20.0, msg, sans(14.0), look.muted)
    return pg_finish(b, y + 140.0)
  }
  let side = b.w >= 1000.0
  let cx = if side { b.x0 + 262.0 } else { b.x0 }
  let cw = if side { b.wrap - 262.0 } else { b.wrap }
  let q = query.to_lower()
  if !side {
    // Inline search slot and package jump chips for narrow screens.
    let sr = rect_of(b.x0, y, b.wrap, 54.0)
    pg_slot(b, ApiSearch, sr)
    y += 62.0
    let mut chip_x = b.x0
    let mut chip_y = y
    let font = mono(8.8)
    let chip_gap = 5.0
    for pkg in data.pkgs {
      let short = pkg.name.split("/").to_array()
      let label = if short.length() > 0 {
        short[short.length() - 1].to_owned()
      } else {
        pkg.name
      }
      let chw = tracked_width(ui, label, font, 0.4) + 14.0
      if chip_x > b.x0 && chip_x + chw > b.x0 + b.wrap {
        chip_x = b.x0
        chip_y += 26.0
      }
      let r = rect_of(chip_x, chip_y, chw, 21.0)
      let hit = pg_new_hit(b, r, "api-jump\t" + pkg.name)
      pg_box(b, r, look.panel, look.rule, 1.0, 2.0, hit, look.accent)
      pg_tracked(b, chip_x + 7.0, chip_y + 6.0, label, font, look.muted, 0.4)
      chip_x += chw + chip_gap
    }
    y = chip_y + 21.0 + 20.0
  }
  let mut shown = 0
  for pkg in data.pkgs {
    // Filter entries.
    let entries : Array[ApiEntry] = []
    for entry in pkg.entries {
      if pg_match_query(entry.sig, entry.doc, q) {
        entries.push(entry)
      }
    }
    if entries.length() == 0 {
      continue
    }
    pg_anchor(b, "pkg:" + pkg.name, y)
    // Package heading, elided so the item count never collides on narrow pages.
    let head_font = serif(if b.w < 760.0 { 23.0 } else { 29.0 })
    let count_label = entries.length().to_string() +
      (if zh { " 项" } else { " items" })
    let clw = text_width(ui, count_label, mono(9.0))
    let head_w = if cw - clw - 16.0 > 80.0 { cw - clw - 16.0 } else { 80.0 }
    let shown_pkg = @text.elide(ui.ctx().backend(), pkg.name, head_font, head_w)
    pg_text(b, cx, y, shown_pkg, head_font, look.ink)
    pg_text(b, cx + cw - clw, y + 12.0, count_label, mono(9.0), look.muted)
    y += 38.0
    pg_line(b, cx, y, cx + cw, y, fade(look.ink, 0.4), 1.0)
    y += 4.0
    let sig_font = mono(if b.w < 520.0 { 9.4 } else { 10.5 })
    let doc_font = sans(12.5)
    let inner = cw - 6.0
    for entry in entries {
      let sig_lines = pg_wrap_code(ui, entry.sig, sig_font, inner)
      let doc_lines = if entry.doc == "" {
        []
      } else {
        wrap_text(ui, entry.doc, doc_font, inner)
      }
      let row_h = 10.0 +
        sig_lines.length().to_double() * 15.8 +
        (if doc_lines.length() > 0 {
          5.0 + doc_lines.length().to_double() * 18.4
        } else {
          0.0
        }) +
        11.0
      let mut sy = y + 10.0
      for line in sig_lines {
        pg_emit_code_line(ui, b, cx, sy, line, sig_font, look)
        sy += 15.8
      }
      if doc_lines.length() > 0 {
        sy += 4.0
        for line in doc_lines {
          pg_text(b, cx, sy, line, doc_font, look.muted)
          sy += 18.4
        }
      }
      y += row_h
      pg_line(b, cx, y, cx + cw, y, look.rule, 1.0)
      shown += 1
    }
    y += 26.0
  }
  if shown == 0 {
    let msg = if q == "" {
      if zh {
        "该构建没有任何公开声明。"
      } else {
        "This build publishes no declarations."
      }
    } else if zh {
      "没有匹配该筛选条件的声明。"
    } else {
      "No declaration matches this filter."
    }
    pg_text(b, cx, y + 18.0, msg, sans(14.5), look.muted)
    y += 70.0
  }
  let end = pg_build_footer(ui, b, y, version, packages, decls)
  pg_finish(b, end)
}
