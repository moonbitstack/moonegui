// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct MastData {
  mut eyebrow : (String, String)
  mut d1 : (String, String)
  mut d2 : (String, String)
  mut lede : (String, String)
  buttons : Array[(String, String, String, Int32)]
  specs : Array[(String, String, String, Bool)]
  chips : Array[String]
}

///|
fn MastData::empty() -> MastData {
  {
    eyebrow: ("", ""),
    d1: ("", ""),
    d2: ("", ""),
    lede: ("", ""),
    buttons: [],
    specs: [],
    chips: [],
  }
}

///|
priv struct HomeFeat {
  num : String
  tone : (String, String)
  meta : String
  title : (String, String)
  body : (String, String)
  more : (String, String)
  href : String
  diagram : Int32
}

///|
priv struct HomeSplit {
  num : String
  tone : (String, String)
  meta : String
  title : (String, String)
  body : (String, String)
  code : String
}

///|
priv struct HomeEx {
  idx : String
  title : (String, String)
  body : (String, String)
  href : String
}

///|
priv struct HomeData {
  mast : MastData
  fhead : Array[(String, String, String)]
  features : Array[HomeFeat]
  splits : Array[HomeSplit]
  exhibits : Array[HomeEx]
}

///|
fn HomeData::empty() -> HomeData {
  {
    mast: MastData::empty(),
    fhead: [],
    features: [],
    splits: [],
    exhibits: [],
  }
}

///|
priv enum GuideBlock {
  GPara(en~ : String, zh~ : String)
  GCode(lang~ : String, file~ : String, copy~ : Bool, code~ : String)
  GOutLabel(en~ : String, zh~ : String)
  GOutput(code~ : String)
  GNote(
    label_en~ : String,
    label_zh~ : String,
    body_en~ : String,
    body_zh~ : String,
  )
  GLink(href~ : String, en~ : String, zh~ : String)
}

///|
priv struct GuideStep {
  id : String
  num : String
  kicker : String
  title : (String, String)
  blocks : Array[GuideBlock]
}

///|
priv struct GuideData {
  mast : MastData
  steps : Array[GuideStep]
}

///|
fn GuideData::empty() -> GuideData {
  { mast: MastData::empty(), steps: [], }
}

///|
priv struct ShowcaseEx {
  id : String
  eyebrow : String
  title : (String, String)
  chips : Array[String]
  p1 : (String, String)
  p2 : (String, String)
}

///|
priv struct ShowcaseData {
  mast : MastData
  exhibits : Array[ShowcaseEx]
}

///|
fn ShowcaseData::empty() -> ShowcaseData {
  { mast: MastData::empty(), exhibits: [], }
}

///|
priv struct ApiEntry {
  sig : String
  doc : String
}

///|
priv struct ApiPkg {
  name : String
  entries : Array[ApiEntry]
}

///|
priv struct ApiData {
  mast : MastData
  pkgs : Array[ApiPkg]
  mut loaded : Bool
}

///|
fn ApiData::empty() -> ApiData {
  { mast: MastData::empty(), pkgs: [], loaded: false, }
}

///|
fn pg_split_fields(line : String) -> Array[String] {
  let out : Array[String] = []
  let n = line.length()
  let mut start = 0
  for i in 0..<n {
    if line[i].to_int() == 9 {
      out.push(line[start:i].to_owned())
      start = i + 1
    }
  }
  if n > start {
    out.push(line[start:n].to_owned())
  }
  out
}

///|
fn pg_unescape(text : String) -> String {
  let out = StringBuilder()
  let chars = text.to_array()
  let n = chars.length()
  let mut i = 0
  while i < n {
    let ch = chars[i]
    if ch == '\\' && i + 1 < n {
      let next = chars[i + 1]
      if next == 'n' {
        out.write_char('\n')
        i += 2
        continue
      } else if next == 't' {
        out.write_char('\t')
        i += 2
        continue
      } else if next == '\\' {
        out.write_char('\\')
        i += 2
        continue
      }
    }
    out.write_char(ch)
    i += 1
  }
  out.to_string()
}

///|
fn pg_field(fields : Array[String], i : Int32) -> String {
  if i < fields.length() {
    pg_unescape(fields[i])
  } else {
    ""
  }
}

///|
fn pg_lines_of(text : String) -> Array[String] {
  let out : Array[String] = []
  for line in text.split("\n") {
    out.push(line.to_owned())
  }
  out
}

///|
fn pg_parse_mast(rec : Array[String], mast : MastData) -> Bool {
  if rec.length() == 0 {
    return true
  }
  match rec[0] {
    "H" => {
      mast.eyebrow = (pg_field(rec, 1), pg_field(rec, 2))
      true
    }
    "D1" => {
      mast.d1 = (pg_field(rec, 1), pg_field(rec, 2))
      true
    }
    "D2" => {
      mast.d2 = (pg_field(rec, 1), pg_field(rec, 2))
      true
    }
    "P" => {
      mast.lede = (pg_field(rec, 1), pg_field(rec, 2))
      true
    }
    "B" => {
      let kind = @string.parse_int(rec[4]) catch { _ => 0 }
      mast.buttons.push(
        (pg_field(rec, 1), pg_field(rec, 2), pg_field(rec, 3), kind),
      )
      true
    }
    "S" => {
      let accent = rec.length() > 4 && rec[4] == "1"
      mast.specs.push(
        (pg_field(rec, 1), pg_field(rec, 2), pg_field(rec, 3), accent),
      )
      true
    }
    "C" => {
      mast.chips.push(pg_field(rec, 1))
      true
    }
    _ => false
  }
}

///|
fn parse_home(text : String) -> HomeData {
  let data = HomeData::empty()
  let recs = pg_lines_of(text)
  let mut i = 0
  while i < recs.length() {
    let rec = pg_split_fields(recs[i])
    if rec.length() == 0 {
      i += 1
      continue
    }
    let tag = rec[0]
    if pg_parse_mast(rec, data.mast) {
      i += 1
      continue
    }
    if tag == "FH" {
      data.fhead.push((pg_field(rec, 1), pg_field(rec, 2), pg_field(rec, 3)))
      i += 1
      continue
    }
    if tag == "F" {
      let diagram = @string.parse_int(rec[12]) catch { _ => 0 }
      data.features.push({
        num: pg_field(rec, 1),
        tone: (pg_field(rec, 2), pg_field(rec, 3)),
        meta: pg_field(rec, 4),
        title: (pg_field(rec, 5), pg_field(rec, 6)),
        body: (pg_field(rec, 7), pg_field(rec, 8)),
        more: (pg_field(rec, 9), pg_field(rec, 10)),
        href: pg_field(rec, 11),
        diagram,
      })
      i += 1
      continue
    }
    if tag == "X" {
      let lines : Array[String] = []
      let mut j = i + 1
      while j < recs.length() {
        let r2 = pg_split_fields(recs[j])
        if r2.length() == 0 || r2[0] != "XL" {
          break
        }
        lines.push(pg_field(r2, 1))
        j += 1
      }
      data.splits.push({
        num: pg_field(rec, 1),
        tone: (pg_field(rec, 2), pg_field(rec, 3)),
        meta: pg_field(rec, 4),
        title: (pg_field(rec, 5), pg_field(rec, 6)),
        body: (pg_field(rec, 7), pg_field(rec, 8)),
        code: lines.join("\n"),
      })
      i = j + 1
      continue
    }
    if tag == "E" {
      data.exhibits.push({
        idx: pg_field(rec, 1),
        title: (pg_field(rec, 2), pg_field(rec, 3)),
        body: (pg_field(rec, 4), pg_field(rec, 5)),
        href: pg_field(rec, 6),
      })
      i += 1
      continue
    }
    i += 1
  }
  data
}

///|
fn pg_current_step(data : GuideData) -> GuideStep? {
  let n = data.steps.length()
  if n == 0 {
    None
  } else {
    Some(data.steps[n - 1])
  }
}

///|
fn parse_guide(text : String) -> GuideData {
  let data = GuideData::empty()
  let recs = pg_lines_of(text)
  let mut i = 0
  let mut in_mast = true
  while i < recs.length() {
    let rec = pg_split_fields(recs[i])
    if rec.length() == 0 {
      i += 1
      continue
    }
    let tag = rec[0]
    if in_mast && pg_parse_mast(rec, data.mast) {
      i += 1
      continue
    }
    if tag == "STEP" {
      in_mast = false
      data.steps.push({
        id: pg_field(rec, 1),
        num: pg_field(rec, 2),
        kicker: pg_field(rec, 3),
        title: (pg_field(rec, 4), pg_field(rec, 5)),
        blocks: [],
      })
      i += 1
      continue
    }
    if tag == "CB" {
      let lines : Array[String] = []
      let mut j = i + 1
      while j < recs.length() {
        let r2 = pg_split_fields(recs[j])
        if r2.length() == 0 || r2[0] != "CL" {
          break
        }
        lines.push(pg_field(r2, 1))
        j += 1
      }
      match pg_current_step(data) {
        Some(step) =>
          step.blocks.push(
            GCode(
              lang=pg_field(rec, 1),
              file=pg_field(rec, 2),
              copy=pg_field(rec, 3) == "1",
              code=lines.join("\n"),
            ),
          )
        None => ()
      }
      i = j + 1
      continue
    }
    if tag == "OB" {
      let lines : Array[String] = []
      let mut j = i + 1
      while j < recs.length() {
        let r2 = pg_split_fields(recs[j])
        if r2.length() == 0 || r2[0] != "OL" {
          break
        }
        lines.push(pg_field(r2, 1))
        j += 1
      }
      match pg_current_step(data) {
        Some(step) => step.blocks.push(GOutput(code=lines.join("\n")))
        None => ()
      }
      i = j + 1
      continue
    }
    match pg_current_step(data) {
      Some(step) =>
        if tag == "P" {
          step.blocks.push(GPara(en=pg_field(rec, 1), zh=pg_field(rec, 2)))
        } else if tag == "OLBL" {
          step.blocks.push(GOutLabel(en=pg_field(rec, 1), zh=pg_field(rec, 2)))
        } else if tag == "N" {
          step.blocks.push(
            GNote(
              label_en=pg_field(rec, 1),
              label_zh=pg_field(rec, 2),
              body_en=pg_field(rec, 3),
              body_zh=pg_field(rec, 4),
            ),
          )
        } else if tag == "A" {
          step.blocks.push(
            GLink(
              href=pg_field(rec, 1),
              en=pg_field(rec, 2),
              zh=pg_field(rec, 3),
            ),
          )
        }
      None => ()
    }
    i += 1
  }
  data
}

///|
fn parse_showcase(text : String) -> ShowcaseData {
  let data = ShowcaseData::empty()
  for raw in pg_lines_of(text) {
    let rec = pg_split_fields(raw)
    if rec.length() == 0 {
      continue
    }
    if pg_parse_mast(rec, data.mast) {
      continue
    }
    if rec[0] == "XH" {
      data.exhibits.push({
        id: pg_field(rec, 1),
        eyebrow: pg_field(rec, 2),
        title: (pg_field(rec, 3), pg_field(rec, 4)),
        chips: [pg_field(rec, 5), pg_field(rec, 6), pg_field(rec, 7)],
        p1: (pg_field(rec, 8), pg_field(rec, 9)),
        p2: (pg_field(rec, 10), pg_field(rec, 11)),
      })
    }
  }
  data
}

///|
fn parse_api(text : String) -> ApiData {
  let data = ApiData::empty()
  for raw in pg_lines_of(text) {
    let rec = pg_split_fields(raw)
    if rec.length() == 0 {
      continue
    }
    if pg_parse_mast(rec, data.mast) {
      continue
    }
    if rec[0] == "PKG" {
      data.pkgs.push({ name: pg_field(rec, 1), entries: [], })
    } else if rec[0] == "DECL" && data.pkgs.length() > 0 {
      let last = data.pkgs[data.pkgs.length() - 1]
      last.entries.push({ sig: pg_field(rec, 1), doc: pg_field(rec, 2), })
    }
  }
  data.loaded = true
  data
}
