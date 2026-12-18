// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The scenes compiled into the site engine: four body exhibits plus the
/// four chrome surfaces every page mounts (header strip, environment panel,
/// footer sheet and overlay scroll rail).
priv enum Scene {
  Home
  TypewriterDeskScene
  WallScene
  LabScene
  HeaderScene
  EnvScene
  FooterScene
  RailScene
}

///|
/// One mounted canvas: its own immediate-mode context, state and pending
/// input. A page may mount several of them.
priv struct Instance {
  canvas_id : String
  scene : Scene
  ctx : @ctx.Ctx
  mut dark : Bool
  mut reduced : Bool
  mut pending : Array[@spec.Event]
  mut last_ms : Double
  mut started : Bool
  mut frame : Int32
  mut shapes : Int32
  home : HomeState
  desk : TypewriterDesk
  wall : WallState
  lab : LabState
  chrome : ChromeState
}

///|
let instances : Map[Int32, Instance] = Map([])

///|
let next_handle : Ref[Int32] = Ref(1)

///|
fn scene_of(name : String) -> Scene {
  match name {
    "typewriter" => TypewriterDeskScene
    "wall" => WallScene
    "lab" => LabScene
    "header" => HeaderScene
    "env" => EnvScene
    "footer" => FooterScene
    "rail" => RailScene
    _ => Home
  }
}

///|
fn make_instance(canvas_id : String, scene : Scene) -> Instance {
  {
    canvas_id,
    scene,
    ctx: @ctx.Ctx::new(Meter::new(), style=style_of(false)),
    dark: false,
    reduced: false,
    pending: [],
    last_ms: -1.0,
    started: false,
    frame: 0,
    shapes: 0,
    home: HomeState::new(),
    desk: TypewriterDesk::new(),
    wall: WallState::new(),
    lab: LabState::new(),
    chrome: ChromeState::new(),
  }
}

///|
/// Mount the compiled engine on the canvas with this element id under the
/// requested scene. Returns a handle for the other exported functions, or 0
/// when the canvas is not present.
#export_name("boot")
pub fn boot(canvas_id : String, scene : String) -> Int32 {
  if !attach_canvas(canvas_id) {
    return 0
  }
  let handle = next_handle.val
  next_handle.val = handle + 1
  instances.set(handle, make_instance(canvas_id, scene_of(scene)))
  handle
}

///|
/// Queue one host event for an instance.
#export_name("push_event")
pub fn push_event(handle : Int32, line : String) -> Unit {
  match instances.get(handle) {
    Some(inst) => {
      let events = decode_line(line)
      for event in events {
        inst.pending.push(event)
      }
    }
    None => ()
  }
}

///|
/// Switch the palette of an instance.
#export_name("set_theme")
pub fn set_theme(handle : Int32, dark : Bool) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.dark = dark
    None => ()
  }
}

///|
/// Tell the instance whether non-essential motion should stand still.
#export_name("set_reduced")
pub fn set_reduced(handle : Int32, reduced : Bool) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.reduced = reduced
    None => ()
  }
}

///|
/// Feed the live lab a new source text and mode (`html` or `dsl`).
#export_name("set_source")
pub fn set_source(handle : Int32, mode : String, text : String) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.lab.set_source(mode, text)
    None => ()
  }
}

///|
/// Replace the chrome state (page, language, theme mode, panel state, time
/// zone, clock, footer stats and scroll flag) from one tab-separated line.
#export_name("set_chrome")
pub fn set_chrome(handle : Int32, line : String) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.chrome.set_line(line)
    None => ()
  }
}

///|
/// Hand the environment panel the list of time zone names it scrolls through.
#export_name("set_zones")
pub fn set_zones(handle : Int32, text : String) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.chrome.set_zones(text)
    None => ()
  }
}

///|
/// Report the page scroll position to the overlay rail drawer.
#export_name("set_rail")
pub fn set_rail(
  handle : Int32,
  scroll : Double,
  total : Double,
  view : Double,
  drag : Bool,
  hover : Bool,
) -> Unit {
  match instances.get(handle) {
    Some(inst) => inst.chrome.set_rail(scroll, total, view, drag, hover)
    None => ()
  }
}

///|
/// Drain the actions queued by the chrome controls this frame as newline
/// separated `verb\targument` lines.
#export_name("take_actions")
pub fn take_actions(handle : Int32) -> String {
  match instances.get(handle) {
    Some(inst) => inst.chrome.take()
    None => ""
  }
}

///|
/// Whether a chrome control was hovered in the last frame, so the page can
/// switch the canvas cursor.
#export_name("hot")
pub fn hot(handle : Int32) -> Int32 {
  match instances.get(handle) {
    Some(inst) => if inst.chrome.hot { 1 } else { 0 }
    None => 0
  }
}

///|
/// A compact JSON readout of the last frame, useful for the page or tests.
#export_name("stats")
pub fn stats(handle : Int32) -> String {
  match instances.get(handle) {
    Some(inst) =>
      "{\"frame\":" +
      inst.frame.to_string() +
      ",\"shapes\":" +
      inst.shapes.to_string() +
      "}"
    None => "{}"
  }
}

///|
fn tick_instance(inst : Instance, now_ms : Double) -> Unit {
  sync_canvas(inst.canvas_id)
  let width = canvas_width(inst.canvas_id)
  let height = canvas_height(inst.canvas_id)
  let dpr = canvas_dpr(inst.canvas_id)
  let now = now_ms / 1000.0
  let dt = if !inst.started {
    inst.started = true
    0.016
  } else {
    @emath.clamp((now_ms - inst.last_ms) / 1000.0, 0.0, 0.1)
  }
  inst.last_ms = now_ms
  let events = inst.pending
  inst.pending = []
  match inst.scene {
    Home =>
      if !inst.home.editing {
        inst.home.tw.on_events(events, now)
      } else {
        // Typing belongs to the focused field; keys do not also strike paper.
        inst.home.tw.settle_pointer(
          inst.ctx.input().is_down(@input.Btn::Primary),
        )
      }
    TypewriterDeskScene => inst.desk.on_events(events, now)
    _ => ()
  }
  let look = look_of(inst.dark)
  inst.ctx.set_style(style_of(inst.dark))
  let vp = @spec.Viewport::new(
    width,
    height,
    dpr~,
    theme=if inst.dark { @spec.ThemeMode::Dark } else { @spec.ThemeMode::Light },
    focused=true,
  )
  let raw = @spec.RawInput::new(vp, now~, dt~, events~)
  let input_raw = @surf.from_moonsurf_input(raw)
  inst.chrome.hot = false
  let out = inst.ctx.run(input_raw, fn(ui) {
    match inst.scene {
      Home =>
        draw_home(ui, inst.home, width, height, look, now, dt, inst.reduced)
      TypewriterDeskScene =>
        draw_typewriter_scene(
          ui,
          inst.desk,
          width,
          height,
          look,
          now,
          dt,
          inst.reduced,
        )
      WallScene =>
        draw_wall_scene(
          ui,
          inst.wall,
          width,
          height,
          look,
          now,
          dt,
          inst.reduced,
        )
      LabScene => draw_lab(ui, inst.lab, width, height, look)
      HeaderScene => draw_header(ui, inst.chrome, width, height, look)
      EnvScene => draw_env(ui, inst.chrome, width, height, look)
      FooterScene => draw_footer(ui, inst.chrome, width, height, look)
      RailScene =>
        draw_rail(ui, inst.chrome, width, height, look, dt, inst.reduced)
    }
  })
  let down = inst.ctx.input().is_down(@input.Btn::Primary)
  match inst.scene {
    Home => {
      inst.home.tw.settle_pointer(down)
      inst.home.tw.advance(dt, inst.reduced)
      inst.home.frames = inst.home.frames + 1
      inst.home.shapes = out.shapes.length()
      inst.home.history.push(out.shapes.length().to_double())
      while inst.home.history.length() > 48 {
        inst.home.history.remove(0) |> ignore
      }
    }
    TypewriterDeskScene => {
      inst.desk.tw.settle_pointer(down)
      inst.desk.tw.advance(dt, inst.reduced)
    }
    _ => ()
  }
  let frame_bg = match inst.scene {
    EnvScene | RailScene => @surf.color_to_rgba(@paint.clear)
    _ => @surf.color_to_rgba(look.bg)
  }
  let frame = @surf.output_to_frame(out, vp, background=frame_bg)
  present_frame(inst.canvas_id, frame)
  inst.frame = inst.frame + 1
  inst.shapes = out.shapes.length()
}

///|
/// Run one frame for an instance. The page's `requestAnimationFrame` loop
/// calls this with the timestamp the browser supplied.
#export_name("tick")
pub fn tick(handle : Int32, now_ms : Double) -> Unit {
  match instances.get(handle) {
    Some(inst) => tick_instance(inst, now_ms)
    None => ()
  }
}
