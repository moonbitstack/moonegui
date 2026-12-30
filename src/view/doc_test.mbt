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
