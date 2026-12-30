// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn to_sem_style(s : @ui.Style) -> @spec.SemStyle {
  @spec.SemStyle::new(
    bg?=s.bg,
    fg?=s.fg,
    border?=s.border_color,
    border_width=match s.border {
      @ui.BorderStyle::None => 0.0
      @ui.BorderStyle::Heavy => 2.0
      _ => 1.0
    },
    radius=s.radius,
    padding=s.padding.left,
  )
}

///|
fn render_widget_and_sem(
  ui : @ctx.Ui,
  node : @ui.RenderNode,
  pal : @ui.Palette,
  focused : @ui.NodeId?,
  hovered : @ui.NodeId?,
  boxes : Array[@ui.HitBox],
  passes_3d : Array[@spec.Pass3D],
  extra_draw : Array[@spec.DrawCmd],
) -> @spec.SemanticNode {
  let is_focused = focused == Some(node.id)
  let is_hovered = hovered == Some(node.id)
  let style = to_sem_style(node.style)
  let mut role = @spec.Role::Container
  let mut label = ""
  let mut value = ""
  let mut checked = false
  let children_sem : Array[@spec.SemanticNode] = []
  let mut box_rect = @emath.Rect::at(ui.rect().min, { x: 0.0, y: 0.0, })
  match node.kind {
    @ui.Empty => ()
    @ui.Spacer(width~, height~) =>
      box_rect = ui.allocate_space({ x: width, y: height, })
    @ui.Row => {
      role = @spec.Role::Row
      box_rect = ui.horizontal(fn(row_ui) {
        for child in node.children {
          children_sem.push(
            render_widget_and_sem(
              row_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
            ),
          )
        }
      })
    }
    @ui.Column => {
      role = @spec.Role::Column
      box_rect = ui.vertical(fn(col_ui) {
        for child in node.children {
          children_sem.push(
            render_widget_and_sem(
              col_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
            ),
          )
        }
      })
    }
    @ui.Grid(columns~) => {
      role = @spec.Role::Grid
      let cols = if columns < 1 { 1 } else { columns }
      box_rect = ui.vertical(fn(g_ui) {
        let mut idx = 0
        while idx < node.children.length() {
          let end = if idx + cols < node.children.length() {
            idx + cols
          } else {
            node.children.length()
          }
          g_ui.horizontal(fn(row_ui) {
            for j in idx..<end {
              children_sem.push(
                render_widget_and_sem(
                  row_ui,
                  node.children[j],
                  pal,
                  focused,
                  hovered,
                  boxes,
                  passes_3d,
                  extra_draw,
                ),
              )
            }
          })
          |> ignore
          idx = end
        }
      })
    }
    @ui.Panel(title~) => {
      role = @spec.Role::Panel
      label = title
      box_rect = ui.panel(fn(p_ui) {
        if !title.is_empty() {
          @widget.heading(p_ui, title) |> ignore
        }
        for child in node.children {
          children_sem.push(
            render_widget_and_sem(
              p_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
            ),
          )
        }
      })
    }
    @ui.Scroll => {
      role = @spec.Role::Scroll
      let avail = ui.available()
      let w = if avail.x > 0.0 { avail.x } else { 240.0 }
      let h = if avail.y > 0.0 { avail.y } else { 160.0 }
      let (_, resp) = @widget.scroll_area(ui, w, h, 0.0, fn(s_ui) {
        for child in node.children {
          children_sem.push(
            render_widget_and_sem(
              s_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
            ),
          )
        }
      })
      box_rect = resp.rect
    }
    @ui.Tabs(labels~, active~) => {
      role = @spec.Role::Tabs
      value = "\{active}"
      let (_, resp) = @widget.tabs(ui, labels, active)
      box_rect = resp.rect
    }
    @ui.Modal(title~, open~) => {
      role = @spec.Role::Modal
      label = title
      if open {
        let vp_rect = ui.ctx().input().screen()
        ui.painter().rect(vp_rect, fill=@paint.Color::rgba(0, 0, 0, 128))
        box_rect = ui.panel(fn(m_ui) {
          @widget.heading(m_ui, title) |> ignore
          for child in node.children {
            children_sem.push(
              render_widget_and_sem(
                m_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
              ),
            )
          }
        })
      }
    }
    @ui.Split(vertical~, ratio~) => {
      role = @spec.Role::Split
      value = "\{ratio}"
      box_rect = if vertical {
        ui.vertical(fn(s_ui) {
          for child in node.children {
            children_sem.push(
              render_widget_and_sem(
                s_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
              ),
            )
          }
        })
      } else {
        ui.horizontal(fn(s_ui) {
          for child in node.children {
            children_sem.push(
              render_widget_and_sem(
                s_ui, child, pal, focused, hovered, boxes, passes_3d, extra_draw,
              ),
            )
          }
        })
      }
    }
    @ui.Text(s) => {
      role = @spec.Role::Text
      label = s
      box_rect = @widget.label(ui, s).rect
    }
    @ui.Heading(level~, text~) => {
      role = @spec.Role::Heading(level)
      label = text
      box_rect = @widget.heading(ui, text).rect
    }
    @ui.Button(s) => {
      role = @spec.Role::Button
      label = s
      let resp = if is_focused {
        @widget.accent_button(ui, s)
      } else {
        @widget.button(ui, s)
      }
      box_rect = resp.rect
    }
    @ui.Input(value=v, placeholder~) => {
      role = @spec.Role::TextInput
      label = placeholder
      value = v
      box_rect = @widget.edit(ui, v, hint=placeholder).1.rect
    }
    @ui.TextArea(value=v, rows~) => {
      role = @spec.Role::TextArea
      value = v
      box_rect = @widget.text_area(ui, v, rows~).1.rect
    }
    @ui.Checkbox(label=lbl, checked=chk) => {
      role = @spec.Role::Checkbox
      label = lbl
      checked = chk
      box_rect = @widget.checkbox(ui, lbl, chk).1.rect
    }
    @ui.Radio(label=lbl, selected=sel) => {
      role = @spec.Role::Radio
      label = lbl
      checked = sel
      box_rect = @widget.radio(ui, lbl, sel).1.rect
    }
    @ui.Switch(checked=chk) => {
      role = @spec.Role::Switch
      checked = chk
      box_rect = @widget.switch(ui, chk).1.rect
    }
    @ui.Slider(value=v, low~, high~) => {
      role = @spec.Role::Slider
      value = "\{v}"
      box_rect = @widget.slider(ui, v, low~, high~).1.rect
    }
    @ui.Select(items~, selected~) => {
      role = @spec.Role::Select
      if selected >= 0 && selected < items.length() {
        value = items[selected]
      }
      box_rect = @widget.combo(ui, items, selected, false).2.rect
    }
    @ui.List(items~, selected~) => {
      role = @spec.Role::List
      if selected >= 0 && selected < items.length() {
        value = items[selected]
      }
      box_rect = @widget.list(ui, items, selected).1.rect
    }
    @ui.Table(headers~, rows~, selected~) => {
      role = @spec.Role::Table
      value = "\{selected}"
      box_rect = @widget.table(ui, headers, rows, selected).1.rect
    }
    @ui.Progress(fraction~, label=lbl) => {
      role = @spec.Role::Progress
      label = lbl
      value = "\{fraction}"
      box_rect = @widget.progress(ui, fraction, label=lbl).rect
    }
    @ui.Spinner(phase~, label=lbl) => {
      role = @spec.Role::Spinner
      label = lbl
      box_rect = @widget.spinner(ui, phase).rect
    }
    @ui.Badge(s) => {
      role = @spec.Role::Badge
      label = s
      box_rect = @widget.badge(ui, s).rect
    }
    @ui.Link(label=lbl, href~) => {
      role = @spec.Role::Link
      label = lbl
      value = href
      box_rect = @widget.hyperlink(ui, lbl).rect
    }
    @ui.Image(id~) => {
      role = @spec.Role::Image
      label = id
      let r = ui.allocate_space({ x: 64.0, y: 64.0, })
      ui
      .painter()
      .add(@paint.Shape::Image(rect=r, name=id, tint=@paint.Color::grey(255)))
      box_rect = r
    }
    @ui.ColorPicker(color~) => {
      role = @spec.Role::ColorPicker
      value = color
      box_rect = ui.horizontal(fn(c_ui) {
        let swatch = c_ui.allocate_space({ x: 18.0, y: 18.0, })
        let fill = match @moonrgba.Color::decode_opt(color) {
          Some(rgba) => rgba_to_color(rgba)
          None => c_ui.style().accent
        }
        c_ui
        .painter()
        .rect(
          swatch,
          fill~,
          stroke=c_ui.style().outline,
          corner=@paint.Corner::same(3.0),
        )
        @widget.badge(c_ui, color) |> ignore
      })
    }
    @ui.Separator => {
      role = @spec.Role::Separator
      box_rect = @widget.separator(ui).rect
    }
    @ui.CanvasSlot(id~) => {
      role = @spec.Role::CanvasSlot
      label = id
      box_rect = ui.allocate_space({ x: 120.0, y: 80.0, })
    }
    @ui.Pass3DSlot(id~, scene_tag~) => {
      role = @spec.Role::CanvasSlot
      label = id
      let r = ui.allocate_space({ x: 160.0, y: 120.0, })
      box_rect = r
      passes_3d.push(@spec.Pass3D::new(id, to_math_rect(r), scene_tag~))
    }
    @ui.Custom(w) => {
      let avail = ui.rect().max.x - ui.rect().min.x
      let (cw, ch) = w.measure(avail)
      let r = ui.allocate_space({ x: cw, y: ch, })
      let mr = to_math_rect(r)
      for cmd in w.draw_pixel(mr, pal, is_focused, is_hovered) {
        extra_draw.push(cmd)
      }
      if node.focusable {
        boxes.push({
          id: node.id,
          bounds: mr,
          focusable: node.focusable,
          disabled: node.disabled,
        })
      }
      return w.semantic(node.id, mr, is_focused, is_hovered)
    }
  }
  let mrect = to_math_rect(box_rect)
  if node.focusable {
    boxes.push({
      id: node.id,
      bounds: mrect,
      focusable: node.focusable,
      disabled: node.disabled,
    })
  }
  @spec.SemanticNode::new(
    node.id.value(),
    role,
    mrect,
    label~,
    value~,
    checked~,
    disabled=node.disabled,
    focused=is_focused,
    style~,
    children=children_sem,
  )
}
