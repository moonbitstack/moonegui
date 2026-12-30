// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Draw an interactive or decorative leaf control inside `rect`.
fn Interp::paint_control(
  self : Interp,
  ui : @ctx.Ui,
  view : View,
  path : @id.Id,
  rect : @emath.Rect,
  layout : @layout.Layout,
) -> Unit {
  match view {
    Button(text~, tag~, kind~, enabled~) => {
      let mut answer = @hit.Response::none(path, rect)
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          answer = match kind {
            Normal => @widget.button(inner, text)
            Accent => @widget.accent_button(inner, text)
            Quiet => @widget.quiet_button(inner, text)
          }
        },
        layout~,
      )
      if answer.clicked {
        self.events.push(Clicked(tag))
      }
    }
    Checkbox(text~, tag~, value~, enabled~) => {
      let mut out = value
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.checkbox(inner, text, value).0
        },
        layout~,
      )
      if out != value {
        self.events.push(Toggled(tag~, value=out))
      }
    }
    Radio(text~, tag~, value~, enabled~) => {
      let mut out = value
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.radio(inner, text, value).0
        },
        layout~,
      )
      if out != value {
        self.events.push(Toggled(tag~, value=out))
      }
    }
    Switch(tag~, value~, enabled~) => {
      let mut out = value
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.switch(inner, value).0
        },
        layout~,
      )
      if out != value {
        self.events.push(Toggled(tag~, value=out))
      }
    }
    Slider(tag~, value~, low~, high~, width~, enabled~) => {
      let mut out = value
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.slider(inner, value, low~, high~, width~).0
        },
        layout~,
      )
      if out != value {
        self.events.push(Moved(tag~, value=out))
      }
    }
    DragValue(tag~, value~, low~, high~, speed~, width~, enabled~) => {
      let mut out = value
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.drag_value(inner, value, low~, high~, speed~, width~).0
        },
        layout~,
      )
      if out != value {
        self.events.push(Moved(tag~, value=out))
      }
    }
    Edit(text~, tag~, hint~, width~, enabled~) => {
      let mut out = text
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.edit(inner, text, hint~, width~).0
        },
        layout~,
      )
      if out != text {
        self.events.push(Edited(tag~, text=out))
      }
    }
    TextArea(text~, tag~, rows~, width~, enabled~) => {
      let mut out = text
      ui.cell(
        path,
        rect,
        fn(inner) {
          if !enabled {
            inner.disable()
          }
          out = @widget.text_area(inner, text, rows~, width~).0
        },
        layout~,
      )
      if out != text {
        self.events.push(Edited(tag~, text=out))
      }
    }
    Combo(items~, tag~, chosen~, open~, width~) => {
      let mut picked = chosen
      let mut unfolded = open
      ui.cell(
        path,
        rect,
        fn(inner) {
          let (now, is_open, _) = @widget.combo(
            inner,
            items,
            chosen,
            open,
            width~,
          )
          picked = now
          unfolded = is_open
        },
        layout~,
      )
      if picked != chosen {
        self.events.push(Chosen(tag~, at=picked))
      }
      if unfolded != open {
        self.events.push(Opened(tag~, open=unfolded))
      }
    }
    Tabs(labels~, tag~, chosen~) => {
      let mut picked = chosen
      ui.cell(
        path,
        rect,
        fn(inner) { picked = @widget.tabs(inner, labels, chosen).0 },
        layout~,
      )
      if picked != chosen {
        self.events.push(Chosen(tag~, at=picked))
      }
    }
    Progress(fraction~, width~, label~) =>
      ui.cell(
        path,
        rect,
        fn(inner) {
          @widget.progress(inner, fraction, width~, label~) |> ignore
        },
        layout~,
      )
    Spinner(phase~) =>
      ui.cell(
        path,
        rect,
        fn(inner) { @widget.spinner(inner, phase) |> ignore },
        layout~,
      )
    Hyperlink(text~, tag~) => {
      let mut answer = @hit.Response::none(path, rect)
      ui.cell(
        path,
        rect,
        fn(inner) { answer = @widget.hyperlink(inner, text) },
        layout~,
      )
      if answer.clicked {
        self.events.push(Clicked(tag))
      }
    }
    Badge(text~, tone~) =>
      ui.cell(
        path,
        rect,
        fn(inner) { @widget.badge(inner, text, tone~) |> ignore },
        layout~,
      )
    Separator =>
      ui.cell(
        path,
        rect,
        fn(inner) { @widget.separator(inner) |> ignore },
        layout~,
      )
    List(items~, tag~, chosen~, height~) => {
      let mut picked = chosen
      ui.cell(
        path,
        rect,
        fn(inner) { picked = @widget.list(inner, items, chosen, height~).0 },
        layout~,
      )
      if picked != chosen {
        self.events.push(Chosen(tag~, at=picked))
      }
    }
    Table(columns~, rows~, tag~, chosen~, width~) => {
      let mut picked = chosen
      ui.cell(
        path,
        rect,
        fn(inner) {
          picked = @widget.table(inner, columns, rows, chosen, width~).0
        },
        layout~,
      )
      if picked != chosen {
        self.events.push(Chosen(tag~, at=picked))
      }
    }
    _ => ()
  }
}
