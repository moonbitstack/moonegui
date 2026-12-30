// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Infinite pan/zoom camera clamped to `[0.1, 8.0]`.
pub struct NodeCamera {
  mut offset : @emath.Vec2
  mut zoom : Double
}

///|
/// Create a default identity `NodeCamera`.
pub fn NodeCamera::new() -> NodeCamera {
  { offset: @emath.zero, zoom: 1.0, }
}

///|
/// Convert a screen coordinate into world space.
pub fn NodeCamera::screen_to_world(
  self : NodeCamera,
  screen : @emath.Vec2,
) -> @emath.Vec2 {
  {
    x: (screen.x - self.offset.x) / self.zoom,
    y: (screen.y - self.offset.y) / self.zoom,
  }
}

///|
/// Convert a world coordinate into screen space.
pub fn NodeCamera::world_to_screen(
  self : NodeCamera,
  world : @emath.Vec2,
) -> @emath.Vec2 {
  {
    x: world.x * self.zoom + self.offset.x,
    y: world.y * self.zoom + self.offset.y,
  }
}

///|
/// Zoom around `screen_anchor` keeping its world coordinate stationary.
pub fn NodeCamera::zoom_at(
  self : NodeCamera,
  screen_anchor : @emath.Vec2,
  factor : Double,
) -> Unit {
  let world_before = self.screen_to_world(screen_anchor)
  self.zoom = @emath.clamp(self.zoom * factor, 0.1, 8.0)
  self.offset = {
    x: screen_anchor.x - world_before.x * self.zoom,
    y: screen_anchor.y - world_before.y * self.zoom,
  }
}

///|
/// Pin direction on a graph node.
#derive(Eq, Debug)
pub(all) enum PinDir {
  In
  Out
}

///|
/// Typed port pin on a graph node.
#derive(Eq, Debug)
pub(all) struct Pin {
  id : String
  dir : PinDir
  type_tag : String
}

///|
/// Node card inside a `NodeEditor`.
#derive(Eq, Debug)
pub(all) struct GraphNode {
  id : String
  title : String
  mut rect : @emath.Rect
  pins : Array[Pin]
  mut selected : Bool
}

///|
/// Directed wire connecting an output pin to an input pin.
#derive(Eq, Debug)
pub(all) struct Wire {
  from_node : String
  from_pin : String
  to_node : String
  to_pin : String
}

///|
/// Compute cubic bezier control points `(p0, c1, c2, p3)` between two pins.
pub fn bezier_wire(
  from : @emath.Vec2,
  to : @emath.Vec2,
) -> (@emath.Vec2, @emath.Vec2, @emath.Vec2, @emath.Vec2) {
  let dx = (to.x - from.x).abs() * 0.5
  let handle = if dx < 40.0 { 40.0 } else { dx }
  (from, { x: from.x + handle, y: from.y, }, { x: to.x - handle, y: to.y, }, to)
}

///|
/// Infinite canvas node-graph editor with cycle rejection and box selection.
pub struct NodeEditor {
  camera : NodeCamera
  nodes : Array[GraphNode]
  wires : Array[Wire]
}

///|
/// Create an empty `NodeEditor`.
pub fn NodeEditor::new() -> NodeEditor {
  { camera: NodeCamera::new(), nodes: [], wires: [], }
}

///|
/// Check whether adding an edge `from -> to` would introduce a cycle.
pub fn NodeEditor::would_create_cycle(
  self : NodeEditor,
  from_node : String,
  to_node : String,
) -> Bool {
  if from_node == to_node {
    return true
  }
  let visited : Map[String, Bool] = Map([])
  let stack : Array[String] = [to_node]
  while !stack.is_empty() {
    let cur = stack.pop().unwrap()
    if cur == from_node {
      return true
    }
    if visited.get(cur).unwrap_or(false) {
      continue
    }
    visited[cur] = true
    for w in self.wires {
      if w.from_node == cur {
        stack.push(w.to_node)
      }
    }
  }
  false
}

///|
/// Connect two pins if doing so does not introduce a cycle.
pub fn NodeEditor::connect(
  self : NodeEditor,
  from_node : String,
  from_pin : String,
  to_node : String,
  to_pin : String,
) -> Bool {
  if self.would_create_cycle(from_node, to_node) {
    return false
  }
  self.wires.push({ from_node, from_pin, to_node, to_pin, })
  true
}

///|
/// Select all nodes intersecting `world_box`.
pub fn NodeEditor::box_select(
  self : NodeEditor,
  world_box : @emath.Rect,
) -> Int32 {
  let mut count = 0
  for i in 0..<self.nodes.length() {
    let hit = !self.nodes[i].rect.intersect(world_box).is_empty()
    self.nodes[i].selected = hit
    if hit {
      count = count + 1
    }
  }
  count
}

///|
/// Translate all currently selected nodes by `delta` in world space.
pub fn NodeEditor::drag_selected(
  self : NodeEditor,
  delta : @emath.Vec2,
) -> Unit {
  for i in 0..<self.nodes.length() {
    if self.nodes[i].selected {
      self.nodes[i].rect = self.nodes[i].rect.translate(delta)
    }
  }
}

///|
/// Interactive 3D orbit/pan/zoom camera slot emitting `@spec.Pass3D`.
pub struct OrbitCamera {
  mut yaw : Double
  mut pitch : Double
  mut distance : Double
  mut target : (Double, Double, Double)
}

///|
/// Create a default `OrbitCamera`.
pub fn OrbitCamera::new() -> OrbitCamera {
  { yaw: 0.6, pitch: 0.4, distance: 5.0, target: (0.0, 0.0, 0.0), }
}

///|
/// Orbit the camera with pitch clamped inside `[-1.5, 1.5]`.
pub fn OrbitCamera::orbit(
  self : OrbitCamera,
  dyaw : Double,
  dpitch : Double,
) -> Unit {
  self.yaw = self.yaw + dyaw
  self.pitch = @emath.clamp(self.pitch + dpitch, -1.5, 1.5)
}

///|
/// Zoom camera distance clamped inside `[0.5, 200.0]`.
pub fn OrbitCamera::zoom(self : OrbitCamera, factor : Double) -> Unit {
  self.distance = @emath.clamp(self.distance * factor, 0.5, 200.0)
}

///|
/// Compute the eye position in world space.
pub fn OrbitCamera::eye(self : OrbitCamera) -> (Double, Double, Double) {
  let cp = @math.cos(self.pitch)
  let x = self.target.0 + self.distance * cp * @math.cos(self.yaw)
  let y = self.target.1 + self.distance * @math.sin(self.pitch)
  let z = self.target.2 + self.distance * cp * @math.sin(self.yaw)
  (x, y, z)
}

///|
/// Update the orbit camera look-at target.
pub fn OrbitCamera::set_target(
  self : OrbitCamera,
  target : (Double, Double, Double),
) -> Unit {
  self.target = target
}

///|
/// Emit a `@spec.Pass3D` viewport descriptor for the given screen rectangle.
pub fn OrbitCamera::to_pass3d(
  self : OrbitCamera,
  rect : @emath.Rect,
  scene_id~ : String = "main",
) -> @spec.Pass3D {
  let _ = self.eye()
  let vp = @moonmath.Rect::new(
    @moonmath.Vec2::new(
      Float::from_double(rect.min.x),
      Float::from_double(rect.min.y),
    ),
    @moonmath.Vec2::new(
      Float::from_double(rect.width()),
      Float::from_double(rect.height()),
    ),
  )
  @spec.Pass3D::new(scene_id, vp, scene_tag=scene_id)
}
