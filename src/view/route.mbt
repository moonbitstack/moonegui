// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// DOM/UI event propagation phase.
#derive(Eq, Debug)
pub(all) enum EventPhase {
  Capture
  Target
  Bubble
}

///|
/// Trace record emitted during `Capture -> Target -> Bubble` routing.
#derive(Eq, Debug)
pub(all) struct RouteStep {
  node : Tag
  phase : EventPhase
}

///|
/// Route an event through `path` (root..target) running Capture, Target, then
/// Bubble. Stops immediately once `should_stop(node, phase)` returns true.
pub fn route_event(
  path : Array[Tag],
  should_stop : (Tag, EventPhase) -> Bool,
) -> Array[RouteStep] {
  let steps : Array[RouteStep] = []
  let n = path.length()
  if n == 0 {
    return steps
  }
  let mut i = 0
  while i < n - 1 {
    let tag = path[i]
    steps.push({ node: tag, phase: Capture, })
    if should_stop(tag, Capture) {
      return steps
    }
    i = i + 1
  }
  let target = path[n - 1]
  steps.push({ node: target, phase: Target, })
  if should_stop(target, Target) {
    return steps
  }
  let mut j = n - 2
  while j >= 0 {
    let tag = path[j]
    steps.push({ node: tag, phase: Bubble, })
    if should_stop(tag, Bubble) {
      return steps
    }
    j = j - 1
  }
  steps
}

///|
/// Scoped keyboard shortcut binding.
#derive(Eq, Debug)
pub(all) struct KeyBinding {
  scope : String
  chord : String
  command : String
}

///|
/// Scoped shortcut registry where local scope overrides `"global"`.
pub struct KeyMap {
  bindings : Array[KeyBinding]
}

///|
/// Create an empty `KeyMap`.
pub fn KeyMap::new() -> KeyMap {
  { bindings: [], }
}

///|
/// Register a shortcut binding in a named scope.
pub fn KeyMap::bind(
  self : KeyMap,
  scope : String,
  chord : String,
  command : String,
) -> Unit {
  self.bindings.push({ scope, chord, command, })
}

///|
/// Resolve `chord` in `scope`, falling back to `"global"`.
pub fn KeyMap::resolve(
  self : KeyMap,
  scope : String,
  chord : String,
) -> String? {
  let mut fallback : String? = None
  for b in self.bindings {
    if b.chord == chord {
      if b.scope == scope {
        return Some(b.command)
      }
      if b.scope == "global" {
        fallback = Some(b.command)
      }
    }
  }
  fallback
}

///|
/// Accessibility tree node derived from a `View`.
#derive(Eq, Debug)
pub(all) struct A11yNode {
  role : String
  label : String
  tag : Tag?
  children : Array[A11yNode]
}

///|
/// Build a lightweight semantic accessibility tree from a `View`.
pub fn build_a11y_tree(view : View) -> A11yNode {
  match view {
    Empty => { role: "none", label: "", tag: None, children: [], }
    Text(text=s, ..) => { role: "text", label: s, tag: None, children: [], }
    Button(text=label, tag~, ..) =>
      { role: "button", label, tag: Some(tag), children: [], }
    Checkbox(text=label, tag~, ..) =>
      { role: "checkbox", label, tag: Some(tag), children: [], }
    Edit(text=val, tag~, ..) =>
      { role: "textbox", label: val, tag: Some(tag), children: [], }
    Slider(tag~, ..) =>
      { role: "slider", label: "", tag: Some(tag), children: [], }
    Separator => { role: "separator", label: "", tag: None, children: [], }
    Row(children=items, ..) => {
      let kids : Array[A11yNode] = []
      for it in items {
        kids.push(build_a11y_tree(it))
      }
      { role: "group", label: "", tag: None, children: kids, }
    }
    Column(children=items, ..) => {
      let kids : Array[A11yNode] = []
      for it in items {
        kids.push(build_a11y_tree(it))
      }
      { role: "group", label: "", tag: None, children: kids, }
    }
    Panel(child=inner, ..) =>
      {
        role: "region",
        label: "",
        tag: None,
        children: [build_a11y_tree(inner)],
      }
    _ => { role: "generic", label: "", tag: None, children: [], }
  }
}
