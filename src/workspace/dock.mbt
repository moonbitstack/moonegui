// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Axis along which a `DockNode::Split` divides its area.
#derive(Eq, Debug)
pub(all) enum SplitAxis {
  Horizontal
  Vertical
}

///|
/// Target zone when dragging a tab onto a pane.
#derive(Eq, Debug)
pub(all) enum DropZone {
  Center
  Left
  Right
  Top
  Bottom
}

///|
/// Recursive docking layout tree of tab groups and binary splits.
#derive(Eq, Debug)
pub(all) enum DockNode {
  Tabs(id~ : String, tabs~ : Array[String], active~ : Int32)
  Split(
    axis~ : SplitAxis,
    ratio~ : Double,
    first~ : DockNode,
    second~ : DockNode,
  )
}

///|
/// Detached floating tool window torn off from the dock tree.
#derive(Eq, Debug)
pub(all) struct FloatingPane {
  tab : String
  rect : @emath.Rect
}

///|
/// Multi-pane docking workspace supporting split/merge, tear-off, and JSON round-trip.
pub struct DockArea {
  mut root : DockNode
  floating : Array[FloatingPane]
}

///|
/// Create a `DockArea` with a single root tab group.
pub fn DockArea::new(tabs : Array[String], active~ : Int32 = 0) -> DockArea {
  { root: Tabs(id="root", tabs~, active~), floating: [], }
}

///|
/// Clamp a split ratio safely into `[0.1, 0.9]`.
pub fn clamp_ratio(ratio : Double) -> Double {
  @emath.clamp(ratio, 0.1, 0.9)
}

///|
fn collect_rects(
  node : DockNode,
  rect : @emath.Rect,
  out : Array[(String, @emath.Rect)],
) -> Unit {
  match node {
    Tabs(id~, ..) => out.push((id, rect))
    Split(axis~, ratio~, first~, second~) => {
      let r = clamp_ratio(ratio)
      match axis {
        Horizontal => {
          let mid = rect.min.x + rect.width() * r
          collect_rects(
            first,
            @emath.Rect::of(rect.min, { x: mid, y: rect.max.y, }),
            out,
          )
          collect_rects(
            second,
            @emath.Rect::of({ x: mid, y: rect.min.y, }, rect.max),
            out,
          )
        }
        Vertical => {
          let mid = rect.min.y + rect.height() * r
          collect_rects(
            first,
            @emath.Rect::of(rect.min, { x: rect.max.x, y: mid, }),
            out,
          )
          collect_rects(
            second,
            @emath.Rect::of({ x: rect.min.x, y: mid, }, rect.max),
            out,
          )
        }
      }
    }
  }
}

///|
/// Compute leaf pane rectangles conserving the total `area`.
pub fn DockArea::layout_rects(
  self : DockArea,
  area : @emath.Rect,
) -> Array[(String, @emath.Rect)] {
  let out : Array[(String, @emath.Rect)] = []
  collect_rects(self.root, area, out)
  out
}

///|
/// Split a target leaf tab group along `zone` inserting `new_tab`.
pub fn split_node(
  node : DockNode,
  target_id : String,
  new_id : String,
  new_tab : String,
  zone : DropZone,
  ratio~ : Double = 0.5,
) -> DockNode {
  match node {
    Tabs(id~, tabs~, active~) =>
      if id != target_id {
        node
      } else {
        match zone {
          Center => {
            let next = tabs.copy()
            next.push(new_tab)
            Tabs(id~, tabs=next, active=next.length() - 1)
          }
          Left =>
            Split(
              axis=Horizontal,
              ratio=clamp_ratio(ratio),
              first=Tabs(id=new_id, tabs=[new_tab], active=0),
              second=Tabs(id~, tabs~, active~),
            )
          Right =>
            Split(
              axis=Horizontal,
              ratio=clamp_ratio(ratio),
              first=Tabs(id~, tabs~, active~),
              second=Tabs(id=new_id, tabs=[new_tab], active=0),
            )
          Top =>
            Split(
              axis=Vertical,
              ratio=clamp_ratio(ratio),
              first=Tabs(id=new_id, tabs=[new_tab], active=0),
              second=Tabs(id~, tabs~, active~),
            )
          Bottom =>
            Split(
              axis=Vertical,
              ratio=clamp_ratio(ratio),
              first=Tabs(id~, tabs~, active~),
              second=Tabs(id=new_id, tabs=[new_tab], active=0),
            )
        }
      }
    Split(axis~, ratio~, first~, second~) =>
      Split(
        axis~,
        ratio~,
        first=split_node(first, target_id, new_id, new_tab, zone, ratio~),
        second=split_node(second, target_id, new_id, new_tab, zone, ratio~),
      )
  }
}

///|
/// Replace the root dock layout tree.
pub fn DockArea::set_root(self : DockArea, root : DockNode) -> Unit {
  self.root = root
}

///|
/// Tear off a tab into a floating window.
pub fn DockArea::tear_off(
  self : DockArea,
  tab : String,
  rect : @emath.Rect,
) -> Unit {
  self.floating.push({ tab, rect, })
}

///|
/// Encode a `DockNode` as deterministic JSON.
pub fn node_to_json(node : DockNode) -> Json {
  match node {
    Tabs(id~, tabs~, active~) => {
      let arr : Array[Json] = []
      for t in tabs {
        arr.push(Json::string(t))
      }
      {
        "kind": Json::string("tabs"),
        "id": Json::string(id),
        "tabs": Json::array(arr),
        "active": Json::number(active.to_double()),
      }
    }
    Split(axis~, ratio~, first~, second~) => {
      let ax = match axis {
        Horizontal => "h"
        Vertical => "v"
      }
      {
        "kind": Json::string("split"),
        "axis": Json::string(ax),
        "ratio": Json::number(ratio),
        "first": node_to_json(first),
        "second": node_to_json(second),
      }
    }
  }
}

///|
/// Decode a `DockNode` from JSON produced by `node_to_json`.
pub fn node_from_json(json : Json) -> DockNode? {
  match json {
    Object(map) =>
      match map.get("kind") {
        Some(String("tabs")) => {
          let id = match map.get("id") {
            Some(String(s)) => s
            _ => return None
          }
          let tabs : Array[String] = []
          match map.get("tabs") {
            Some(Array(arr)) =>
              for item in arr {
                match item {
                  String(s) => tabs.push(s)
                  _ => return None
                }
              }
            _ => return None
          }
          let active = match map.get("active") {
            Some(Number(n, ..)) => n.to_int()
            _ => 0
          }
          Some(Tabs(id~, tabs~, active~))
        }
        Some(String("split")) => {
          let axis = match map.get("axis") {
            Some(String("h")) => Horizontal
            Some(String("v")) => Vertical
            _ => return None
          }
          let ratio = match map.get("ratio") {
            Some(Number(n, ..)) => clamp_ratio(n)
            _ => 0.5
          }
          let first = match map.get("first") {
            Some(j) =>
              match node_from_json(j) {
                Some(n) => n
                None => return None
              }
            None => return None
          }
          let second = match map.get("second") {
            Some(j) =>
              match node_from_json(j) {
                Some(n) => n
                None => return None
              }
            None => return None
          }
          Some(Split(axis~, ratio~, first~, second~))
        }
        _ => None
      }
    _ => None
  }
}

///|
/// Serialize the root dock layout tree to a JSON string.
pub fn DockArea::to_json_str(self : DockArea) -> String {
  @moonjson.dumps(node_to_json(self.root))
}

///|
/// Parse a dock layout JSON string back into a `DockArea`.
pub fn DockArea::from_json_str(raw : String) -> DockArea? {
  let json = @moonjson.loads(raw, flavor=@moonjson.strict) catch {
    _ => return None
  }
  match node_from_json(json) {
    Some(root) => Some({ root, floating: [], })
    None => None
  }
}
