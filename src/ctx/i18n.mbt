// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Runtime UI localizer backed by `@mooni18n.Catalog`, supporting BCP 47
/// locale negotiation, live switching, fallback-locale lookup, CLDR plural
/// rules, and ICU message formatting.
pub struct Localizer {
  catalog : &@mooni18n.Catalog
  mut locale : @mooni18n.Locale
  supported : Array[@mooni18n.Locale]
  fallback : @mooni18n.Locale
}

///|
pub fn Localizer::new(
  catalog : &@mooni18n.Catalog,
  supported : Array[@mooni18n.Locale],
  fallback : @mooni18n.Locale,
) -> Localizer {
  let initial = if supported.is_empty() { fallback } else { supported[0] }
  { catalog, locale: initial, supported, fallback, }
}

///|
pub fn Localizer::locale(self : Localizer) -> @mooni18n.Locale {
  self.locale
}

///|
pub fn Localizer::set_locale(
  self : Localizer,
  locale : @mooni18n.Locale,
) -> Unit {
  self.locale = locale
}

///|
/// Negotiates the best matching locale from an HTTP `Accept-Language` or user
/// preference list, updates `self.locale`, and returns the selected locale.
pub fn Localizer::negotiate(
  self : Localizer,
  accept_language : String,
) -> @mooni18n.Locale {
  let chosen = @mooni18n.negotiate_locale(
    accept_language,
    self.supported,
    self.fallback,
  )
  self.locale = chosen
  chosen
}

///|
fn lookup_with_fallback(
  catalog : &@mooni18n.Catalog,
  locale : @mooni18n.Locale,
  fallback : @mooni18n.Locale,
  key : String,
  count : Int32?,
) -> String {
  match count {
    Some(n) => {
      let cat = @mooni18n.cardinal(locale, n)
      match catalog.lookup_plural(locale, key, cat) {
        Some(hit) => hit
        None =>
          match catalog.lookup(locale, key) {
            Some(hit) => hit
            None => {
              let fb_cat = @mooni18n.cardinal(fallback, n)
              match catalog.lookup_plural(fallback, key, fb_cat) {
                Some(hit) => hit
                None => catalog.lookup(fallback, key).unwrap_or(key)
              }
            }
          }
      }
    }
    None =>
      match catalog.lookup(locale, key) {
        Some(hit) => hit
        None => catalog.lookup(fallback, key).unwrap_or(key)
      }
  }
}

///|
/// Translates `key` in the active locale (falling back to `fallback` then
/// raw `key`) and formats arguments via `@mooni18n.format_icu`.
pub fn Localizer::tr(
  self : Localizer,
  key : String,
  args~ : Map[String, String] = Map([]),
  count~ : Int32? = None,
) -> String {
  let tpl = lookup_with_fallback(
    self.catalog,
    self.locale,
    self.fallback,
    key,
    count,
  )
  let merged : Map[String, String] = Map([])
  for k, v in args {
    merged[k] = v
  }
  match count {
    Some(n) => if !merged.contains("count") { merged["count"] = n.to_string() }
    None => ()
  }
  @mooni18n.format_icu(self.locale, tpl, merged, count~)
}
