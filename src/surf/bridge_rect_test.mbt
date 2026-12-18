// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "output_to_frame keeps rectangle extent, not absolute corner" {
  let ctx = @ctx.Ctx::new(@back.Rec::new(), style=@ctx.light)
  let screen = @emath.Rect::of({ x: 0.0, y: 0.0, }, { x: 200.0, y: 120.0, })
  let area = @emath.Rect::of({ x: 20.0, y: 12.0, }, { x: 140.0, y: 56.0, })
  let out = ctx.run(@input.Raw::new(screen), fn(ui) {
    ui
    .painter()
    .rect(
      area,
      fill=@paint.Color::rgb(207, 74, 32),
      corner=@paint.Corner::same(2.0),
    )
  })
  let frame = @surf.output_to_frame(out, @spec.Viewport::new(200.0, 120.0))
  let mut found = false
  for cmd in frame.draw {
    match cmd {
      @spec.DrawCmd::Rect(rect~, radius~, ..) => {
        assert_true(radius == 2.0)
        assert_true(rect.origin.x == 20.0)
        assert_true(rect.origin.y == 12.0)
        assert_true(rect.size.x == 120.0)
        assert_true(rect.size.y == 44.0)
        found = true
      }
      _ => ()
    }
  }
  assert_true(found)
}

///|
test "output_to_frame clip rectangles carry their extent" {
  let ctx = @ctx.Ctx::new(@back.Rec::new(), style=@ctx.light)
  let screen = @emath.Rect::of({ x: 0.0, y: 0.0, }, { x: 200.0, y: 120.0, })
  let clip = @emath.Rect::of({ x: 10.0, y: 8.0, }, { x: 90.0, y: 48.0, })
  let out = ctx.run(@input.Raw::new(screen), fn(ui) {
    ui
    .painter()
    .sub(clip)
    .rect(
      @emath.Rect::of({ x: 0.0, y: 0.0, }, { x: 200.0, y: 120.0, }),
      fill=@paint.Color::rgb(1, 2, 3),
    )
  })
  let frame = @surf.output_to_frame(out, @spec.Viewport::new(200.0, 120.0))
  let mut found = false
  for cmd in frame.draw {
    match cmd {
      @spec.DrawCmd::PushClip(rect) => {
        assert_true(rect.origin.x == 10.0)
        assert_true(rect.origin.y == 8.0)
        assert_true(rect.size.x == 80.0)
        assert_true(rect.size.y == 40.0)
        found = true
      }
      _ => ()
    }
  }
  assert_true(found)
}
