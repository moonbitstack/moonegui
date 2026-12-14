// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "from_html compiles HTML controls and flex rows into a declarative View" {
  let html =
    #|<section>
    #|  <h1>Control Panel</h1>
    #|  <div style="flex-direction: row">
    #|    <button class="accent" data-tag="10">Run</button>
    #|    <input type="checkbox" data-label="Auto" data-tag="11" checked />
    #|  </div>
    #|  <hr />
    #|  <p>Ready</p>
    #|</section>
  let v = @view.from_html(html)
  let rec = @back.Rec::new()
  let ctx = @ctx.Ctx::new(rec)
  let interp = @view.Interp::new()
  let screen = @emath.Rect::of({ x: 0, y: 0, }, { x: 640, y: 480, })
  let raw : @input.Raw = {
    screen,
    events: [],
    time: 0.0,
    dt: 0.016,
    focused: true,
  }
  let out = ctx.run(raw, fn(ui) { interp.show(ui, [v]) })
  assert_true(out.shapes.length() > 0)
}
