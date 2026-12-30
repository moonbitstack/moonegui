// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "from_markdown compiles headings tasks tables quotes and code fences" {
  let md =
    #|# Title
    #|
    #|- [x] Done
    #|- [ ] Todo
    #|
    #|> Quote
    #|
    #|| A | B |
    #|| --- | --- |
    #|| 1 | 2 |
    #|
    #|```mbt
    #|let x = 1
    #|```
  let v = @view.from_markdown(md)
  match v {
    Column(children=items, ..) => assert_true(items.length() >= 6)
    _ => fail("expected column view")
  }
}

///|
test "from_html compiles textarea table and grid layout" {
  let html =
    #|<div style="display: grid" data-cols="2"><textarea rows="4">hello</textarea><button>OK</button></div>
  let v = @view.from_html(html)
  match v {
    Grid(columns=2, children=items, ..) => {
      assert_eq(items.length(), 2)
      match items[0] {
        TextArea(text="hello", rows=4, ..) => ()
        _ => fail("expected textarea")
      }
      match items[1] {
        Button(text="OK", ..) => ()
        _ => fail("expected button")
      }
    }
    _ => fail("expected 2-column grid view")
  }
  let tbl_v = @view.from_html(
    (
      #|<table><thead><tr><th>A</th><th>B</th></tr></thead><tbody><tr><td>1</td><td>2</td></tr></tbody></table>
    ),
  )
  match tbl_v {
    Table(columns=cols, rows=rs, ..) => {
      assert_eq(cols, ["A", "B"])
      assert_eq(rs, [["1", "2"]])
    }
    Column(children=items, ..) => assert_true(items.length() >= 1)
    _ => fail("expected table or column view")
  }
}
