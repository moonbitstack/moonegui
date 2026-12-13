// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "color and input round-trip between moonegui and moonsurf" {
  let rgba = @moonrgba.Color::rgb(37, 99, 235)
  let c = @surf.rgba_to_color(rgba)
  assert_eq(c, @paint.Color::rgb(37, 99, 235))
  let back = @surf.color_to_rgba(c)
  assert_eq(back.rgb8(), (37, 99, 235))
  let raw = @spec.RawInput::new(@spec.Viewport::new(400.0, 300.0), events=[
    @spec.Event::Pointer(
      kind=@spec.PointerKind::Down,
      x=12.0,
      y=24.0,
      button=Some(@spec.PointerButton::Primary),
      mods=@spec.Modifiers::none(),
    ),
    @spec.Event::Text("hi"),
  ])
  let mapped = @surf.from_moonsurf_input(raw)
  assert_eq(mapped.events.length(), 2)
}

///|
test "EguiApp implements moonsurf spec.App" {
  let app = @surf.EguiApp::new(
    fn(ui) { @widget.button(ui, "Save") |> ignore },
    title=Some("Settings"),
  )
  let vp = @spec.Viewport::new(320.0, 200.0)
  let frame = @spec.App::step(app, @spec.RawInput::new(vp))
  assert_eq(frame.title, Some("Settings"))
  assert_true(frame.draw.length() > 0)
}

///|
test "EguiEngine drives moonsurf ui Runtime with unified events, theme, and 3D pass" {
  let hits : Array[String] = []
  let keymap = @ui.KeyMap::new().bind(
    @ui.Shortcut::new(
      @spec.Key::Char('s'),
      mods=@spec.Modifiers::new(ctrl=true),
    ),
    "save",
  )
  let runtime = @ui.Runtime::new(
    0,
    fn(model, msg : String) {
      hits.push(msg)
      if msg == "inc" {
        model + 1
      } else {
        model
      }
    },
    fn(model) {
      @ui.col("root", [
        @ui.heading("hdr", "Count \{model}"),
        @ui.button("btn", "Add").on_click_msg("inc"),
        @ui.checkbox("chk", "Enable").on_toggle(fn(_) { "toggled" }),
        @ui.slot3d("vp3d", scene_tag="main"),
      ]).on_capture(@ui.EventKind::Click, fn(ctx, _) {
        ctx.stop_propagation()
        None
      })
    },
    engine=@surf.EguiEngine::new(),
    keymap~,
    theme=@ui.Theme::default(
      mode=@spec.ThemeMode::Scheduled(light_hour=7, dark_hour=19),
    ),
  )
  runtime.set_clock_hour(22)
  let vp = @spec.Viewport::new(400.0, 320.0)
  let frame1 = @spec.App::step(runtime, @spec.RawInput::new(vp))
  assert_true(frame1.draw.length() > 0)
  assert_eq(frame1.semantic.length(), 1)
  assert_eq(frame1.passes_3d.length(), 1)

  // Ctrl+S shortcut fires even before pointer click.
  @spec.App::step(
    runtime,
    @spec.RawInput::new(vp, events=[
      @spec.Event::KeyDown(
        key=@spec.Key::Char('s'),
        mods=@spec.Modifiers::new(ctrl=true),
        repeat=false,
      ),
    ]),
  )
  |> ignore
  assert_eq(hits.length(), 1)
  assert_eq(hits[0], "save")
}

///|
test "shapes_to_draw_cmds coalesces consecutive identical clip rects" {
  let clip : @emath.Rect = {
    min: { x: 10.0, y: 10.0, },
    max: { x: 200.0, y: 120.0, },
  }
  let box : @emath.Rect = {
    min: { x: 20.0, y: 20.0, },
    max: { x: 60.0, y: 40.0, },
  }
  let s = @paint.Shape::Rect(
    rect=box,
    corner=@paint.square,
    fill=@paint.Color::rgb(255, 0, 0),
    stroke=@paint.no_stroke,
  )
  let cmds = @surf.shapes_to_draw_cmds([
    { clip, shape: s, },
    { clip, shape: s, },
    { clip, shape: s, },
  ])
  let mut pushes = 0
  let mut pops = 0
  for cmd in cmds {
    match cmd {
      @spec.DrawCmd::PushClip(_) => pushes = pushes + 1
      @spec.DrawCmd::PopClip => pops = pops + 1
      _ => ()
    }
  }
  assert_eq(pushes, 1)
  assert_eq(pops, 1)
  assert_eq(cmds.length(), 5)
}

///|
test "EguiEngine handles 200-frame 20-widget stress loop deterministically" {
  let rt = @ui.Runtime::new(
    0,
    fn(m, msg : Int32) { m + msg },
    fn(m) {
      let items : Array[@ui.Node[Int32]] = []
      for i in 0..<20 {
        items.push(@ui.button("b-\{i}", "Item \{i} (\{m})").on_click_msg(1))
      }
      @ui.col("stress", items)
    },
    engine=@surf.EguiEngine::new(),
  )
  let vp = @spec.Viewport::new(400.0, 800.0)
  let first = @spec.App::step(rt, @spec.RawInput::new(vp))
  for _ in 0..<199 {
    let f = @spec.App::step(rt, @spec.RawInput::new(vp))
    assert_eq(f.draw.length(), first.draw.length())
  }
}

///|
priv struct TestCustomWidget {
  label : String
}

///|
impl @ui.Widget for TestCustomWidget with fn widget_name(_self) {
  "test-custom"
}

///|
impl @ui.Widget for TestCustomWidget with fn measure(_self, _avail) {
  (80.0, 24.0)
}

///|
impl @ui.Widget for TestCustomWidget with fn draw_pixel(
  self,
  rect,
  pal,
  _focused,
  _hovered,
) {
  ignore(self)
  [
    @spec.DrawCmd::Rect(
      rect~,
      radius=4.0,
      fill=Some(@spec.Fill::Solid(pal.accent)),
      stroke=None,
    ),
  ]
}

///|
impl @ui.Widget for TestCustomWidget with fn draw_cells(
  _self,
  _grid,
  _x,
  _y,
  _w,
  _h,
  _pal,
  _focused,
  _hovered,
) {
  ()
}

///|
impl @ui.Widget for TestCustomWidget with fn semantic(
  self,
  id,
  rect,
  focused,
  _hovered,
) {
  @spec.SemanticNode::new(
    id.value(),
    @spec.Role::Custom("test-custom"),
    rect,
    label=self.label,
    focused~,
  )
}

///|
test "EguiEngine renders Custom(&Widget) draw commands and semantic" {
  let rt = @ui.Runtime::new(
    0,
    fn(model, _msg : Int32) { model },
    fn(_model) {
      @ui.custom("cw", TestCustomWidget::{ label: "dial", }, focusable=true)
    },
    engine=@surf.EguiEngine::new(),
  )
  let vp = @spec.Viewport::new(320.0, 240.0)
  let frame = @spec.App::step(rt, @spec.RawInput::new(vp))
  assert_true(frame.draw.length() >= 1)
  assert_eq(frame.semantic.length(), 1)
  assert_eq(frame.semantic[0].label, "dial")
  assert_eq(frame.semantic[0].role, @spec.Role::Custom("test-custom"))
}

///|
test "from_moonsurf_event maps Touch and ImeCommit" {
  let touch_down = @spec.Event::Touch(
    id=1,
    kind=@spec.PointerKind::Down,
    x=12.0,
    y=34.0,
    pressure=0.8,
    mods=@spec.Modifiers::none(),
  )
  assert_eq(
    @surf.from_moonsurf_event(touch_down),
    Some(
      @input.Event::PointerButton(
        at={ x: 12.0, y: 34.0, },
        btn=@input.Btn::Primary,
        down=true,
        mods=@input.none,
      ),
    ),
  )
  assert_eq(
    @surf.from_moonsurf_event(@spec.Event::ImeCommit("你好")),
    Some(@input.Event::Text("你好")),
  )
  assert_eq(
    @surf.from_moonsurf_event(
      @spec.Event::ImePreedit(text="ni", cursor_start=0, cursor_end=2),
    ),
    None,
  )
  assert_eq(
    @surf.from_moonsurf_event(
      @spec.Event::FileDrop(paths=["a.png"], x=1.0, y=2.0),
    ),
    None,
  )
}
