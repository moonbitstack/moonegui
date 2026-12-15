// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "Localizer negotiates locale, switches live, pluralizes, and falls back" {
  let en = @mooni18n.Locale::parse("en-US")
  let zh = @mooni18n.Locale::parse("zh-CN")
  let cat = @mooni18n.MapCatalog::new()
  cat.insert(en, "save", "Save {file}")
  cat.insert(zh, "save", "保存 {file}")
  cat.insert(en, "only_en", "English fallback")
  cat.insert_plural(en, "items", @mooni18n.PluralCategory::One, "{count} item")
  cat.insert_plural(
    en,
    "items",
    @mooni18n.PluralCategory::Other,
    "{count} items",
  )
  cat.insert_plural(
    zh,
    "items",
    @mooni18n.PluralCategory::Other,
    "共 {count} 项",
  )

  let loc = @ctx.Localizer::new(cat, [en, zh], en)
  assert_eq(loc.negotiate("zh-CN,en;q=0.8").to_tag(), "zh-CN")
  assert_eq(loc.tr("save", args=Map([("file", "main.mbt")])), "保存 main.mbt")
  assert_eq(loc.tr("items", count=Some(5)), "共 5 项")
  // Missing in zh-CN must fall back to en-US, and unknown key to raw key
  assert_eq(loc.tr("only_en"), "English fallback")
  assert_eq(loc.tr("unknown.key"), "unknown.key")

  loc.set_locale(en)
  assert_eq(loc.tr("items", count=Some(1)), "1 item")
  assert_eq(loc.tr("items", count=Some(3)), "3 items")
}
