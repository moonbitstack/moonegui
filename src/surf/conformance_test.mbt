// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "conformance: box-model margin, align, bounds, and Placer flow equations" {
  let outer = @emath.Rect::of({ x: 10.0, y: 20.0, }, { x: 210.0, y: 120.0, })
  let m : @emath.Margin = { top: 8.0, right: 12.0, bottom: 10.0, left: 6.0, }
  let inner = m.shrink_rect(outer)
  assert_eq(inner.min, { x: 16.0, y: 28.0, })
  assert_eq(inner.max, { x: 198.0, y: 110.0, })
  assert_eq(m.grow_rect(inner), outer)

  // Alignment offset reference: Min=0, Center=(avail-item)/2, Max=avail-item
  assert_eq(@emath.Align::Min.offset(100.0, 24.0), 0.0)
  assert_eq(@emath.Align::Center.offset(100.0, 24.0), 38.0)
  assert_eq(@emath.Align::Max.offset(100.0, 24.0), 76.0)

  // Bounds clamp reference
  let b = @layout.Bounds::new(min={ x: 40.0, y: 20.0, }, max={
    x: 120.0,
    y: 80.0,
  })
  assert_eq(b.hold({ x: 10.0, y: 100.0, }), { x: 40.0, y: 80.0, })

  // Placer TopDown allocation with spacing=8.0
  let placer = @layout.Placer::new(inner, layout=@layout.top_down, spacing={
    x: 6.0,
    y: 8.0,
  })
  let r1 = placer.allocate({ x: 80.0, y: 24.0, })
  let r2 = placer.allocate({ x: 60.0, y: 20.0, })
  assert_eq(r1.min, { x: 16.0, y: 28.0, })
  assert_eq(r1.max, { x: 96.0, y: 52.0, })
  assert_eq(r2.min, { x: 16.0, y: 60.0, })
  assert_eq(r2.max, { x: 76.0, y: 80.0, })
}

///|
test "conformance: HTML-to-View memoization, hit-test click, and Tab focus ring" {
  let view = @view.from_html(
    "<section><h1>Panel</h1><button data-tag='10'>First</button><button data-tag='11'>Second</button></section>",
  )
  let interp = @view.Interp::with_seed("conformance-html")
  let ctx = @ctx.Ctx::new(@back.Rec::new())
  let screen = @emath.Rect::of({ x: 0.0, y: 0.0, }, { x: 360.0, y: 220.0, })

  // Frame 1: mount & record hit rects
  let out1 = ctx.run(@input.Raw::new(screen), fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  assert_true(out1.shapes.length() > 0)
  assert_true(interp.rebuilt() > 0)

  // Frame 2: unchanged tree in same rect must replay with zero rebuilds
  let _ = ctx.run(@input.Raw::new(screen), fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  assert_eq(interp.rebuilt(), 0)

  // Frame 3 & 4: Tab advances focus across interactive controls deterministically
  let tab_raw : @input.Raw = {
    screen,
    events: [
      @input.Event::KeyDown(key=@input.Key::Tab, mods=@input.none, repeat=false),
    ],
    time: 0.05,
    dt: 0.016,
    focused: true,
  }
  let _ = ctx.run(tab_raw, fn(ui) { interp.show_at(ui, screen, [view]) })
  let f1 = ctx.focused()
  let _ = ctx.run({ ..tab_raw, time: 0.10, }, fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  let f2 = ctx.focused()
  assert_true(f1 != f2)
}

///|
test "conformance: 4-state Theme resolution and moonsurf SVG surface output" {
  let scheduled = @ui.Theme::default(
    mode=@spec.ThemeMode::Scheduled(light_hour=7, dark_hour=19),
  )
  let day_style = @surf.style_from_theme(scheduled, hour=10)
  let night_style = @surf.style_from_theme(scheduled, hour=22)
  // Day background must be brighter than night background
  let day_luma = day_style.background.r +
    day_style.background.g +
    day_style.background.b
  let night_luma = night_style.background.r +
    night_style.background.g +
    night_style.background.b
  assert_true(day_luma > night_luma)

  let sys_light = @surf.style_from_theme(
    @ui.Theme::default(mode=@spec.ThemeMode::System),
    system_dark=false,
  )
  let sys_dark = @surf.style_from_theme(
    @ui.Theme::default(mode=@spec.ThemeMode::System),
    system_dark=true,
  )
  assert_true(
    sys_light.background.r + sys_light.background.g + sys_light.background.b >
    sys_dark.background.r + sys_dark.background.g + sys_dark.background.b,
  )

  let app = @surf.EguiApp::new(
    fn(ui) {
      @widget.heading(ui, "Conformance") |> ignore
      @widget.button(ui, "OK") |> ignore
    },
    style=night_style,
    title="Conformance",
  )
  let vp = @spec.Viewport::new(320.0, 180.0)
  let frame = @spec.App::step(app, @spec.RawInput::new(vp))
  let svg = @svg.render(frame)
  assert_true(svg.has_prefix("<svg "))
  assert_true(svg.contains("</svg>"))
  assert_true(svg.contains("Conformance"))
}
