// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "from_html builds the same tree as the constructors" {
  let direct = @view.column([
    @view.heading("Account"),
    @view.paragraph("Ready"),
    @view.row([
      @view.accent_button("Run", @view.Tag::new(10)),
      @view.checkbox("Auto", @view.Tag::new(11), true),
    ]),
  ])
  let parsed = @view.from_html(
    "<section><h1>Account</h1><p>Ready</p><div style='flex-direction: row'><button class='accent' data-tag='10'>Run</button><input type='checkbox' data-label='Auto' data-tag='11' checked /></div></section>",
  )
  assert_true(direct == parsed)
}

///|
test "from_html maps text input, range input, quiet button and rule" {
  let view = @view.from_html(
    "<section><input type='text' value='Ada' placeholder='name' data-tag='13' /><input type='range' value='0.4' min='0' max='2' data-tag='14' /><button class='quiet' data-tag='15'>Hold</button><hr /></section>",
  )
  assert_true(
    view ==
    @view.column([
      @view.edit("Ada", @view.Tag::new(13), hint="name"),
      @view.slider(@view.Tag::new(14), 0.4, low=0.0, high=2.0),
      @view.quiet_button("Hold", @view.Tag::new(15)),
      @view.separator(),
    ]),
  )
}

///|
test "parsed tree settles and reuses its root column on the next frame" {
  let view = @view.from_html(
    "<section><h1>Live</h1><button data-tag='7'>Run</button></section>",
  )
  let interp = @view.Interp::with_seed("html-tree-extra")
  let ctx = @ctx.Ctx::new(@back.Rec::new())
  let screen = @emath.Rect::of({ x: 0.0, y: 0.0, }, { x: 320.0, y: 160.0, })
  let _ = ctx.run(@input.Raw::new(screen), fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  let first_rebuilt = interp.rebuilt()
  assert_true(first_rebuilt > 0)
  let _ = ctx.run(@input.Raw::new(screen), fn(ui) {
    interp.show_at(ui, screen, [view])
  })
  assert_eq(interp.rebuilt(), 0)
  assert_true(interp.reused() > 0)
}
