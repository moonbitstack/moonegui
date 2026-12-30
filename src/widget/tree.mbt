// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Hierarchical node used by virtualized `TreeView`.
pub struct TreeNode {
  id : String
  label : String
  children : Array[TreeNode]
}

///|
/// Create a tree node.
pub fn TreeNode::new(
  id : String,
  label : String,
  children~ : Array[TreeNode] = [],
) -> TreeNode {
  { id, label, children, }
}

///|
/// Flattened visible row entry for virtualized rendering.
#derive(Eq, Debug)
pub(all) struct TreeRow {
  id : String
  label : String
  depth : Int32
  has_children : Bool
  expanded : Bool
}

///|
/// Virtualized tree view maintaining expanded node ids lazily.
pub struct TreeView {
  roots : Array[TreeNode]
  expanded : Map[String, Bool]
  mut selected : String?
}

///|
/// Create a `TreeView` with root nodes initially collapsed.
pub fn TreeView::new(roots : Array[TreeNode]) -> TreeView {
  { roots, expanded: Map([]), selected: None, }
}

///|
/// Select a node by id.
pub fn TreeView::select(self : TreeView, id : String?) -> Unit {
  self.selected = id
}

///|
/// Toggle expanded state for node `id`.
pub fn TreeView::toggle(self : TreeView, id : String) -> Bool {
  let cur = self.expanded.get(id).unwrap_or(false)
  let next = !cur
  self.expanded[id] = next
  next
}

///|
fn flatten_node(
  node : TreeNode,
  depth : Int32,
  expanded : Map[String, Bool],
  out : Array[TreeRow],
) -> Unit {
  let has_kids = !node.children.is_empty()
  let is_open = has_kids && expanded.get(node.id).unwrap_or(false)
  out.push({
    id: node.id,
    label: node.label,
    depth,
    has_children: has_kids,
    expanded: is_open,
  })
  if is_open {
    for child in node.children {
      flatten_node(child, depth + 1, expanded, out)
    }
  }
}

///|
/// Flatten only expanded branches into rows for virtual scrolling.
pub fn TreeView::visible_rows(self : TreeView) -> Array[TreeRow] {
  let out : Array[TreeRow] = []
  for root in self.roots {
    flatten_node(root, 0, self.expanded, out)
  }
  out
}
