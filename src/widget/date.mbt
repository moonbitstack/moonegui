// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Calendar date value `(year, month 1..12, day 1..31)`.
#derive(Eq, Debug)
pub(all) struct CalendarDate {
  year : Int32
  month : Int32
  day : Int32
}

///|
/// True for Gregorian leap years.
pub fn is_leap_year(year : Int32) -> Bool {
  (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

///|
/// Number of days in `(year, month)`.
pub fn days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap_year(year) { 29 } else { 28 }
    _ => 30
  }
}

///|
/// Fixed-offset timezone descriptor (`minutes` east of UTC).
#derive(Eq, Debug)
pub(all) struct TzOption {
  name : String
  offset_minutes : Int32
}

///|
/// Date and timezone picker keeping the underlying UTC epoch seconds immutable.
pub struct DatePicker {
  mut view_year : Int32
  mut view_month : Int32
  mut selected : CalendarDate
  mut utc_seconds : Int64
  mut tz : TzOption
}

///|
/// Create a `DatePicker` initialized to a date, UTC epoch seconds, and timezone.
pub fn DatePicker::new(
  selected : CalendarDate,
  utc_seconds : Int64,
  tz~ : TzOption = { name: "UTC", offset_minutes: 0, },
) -> DatePicker {
  {
    view_year: selected.year,
    view_month: selected.month,
    selected,
    utc_seconds,
    tz,
  }
}

///|
/// Advance displayed calendar month by `delta` months.
pub fn DatePicker::shift_month(self : DatePicker, delta : Int32) -> Unit {
  let total = self.view_year * 12 + (self.view_month - 1) + delta
  let mut y = total / 12
  let mut m = total % 12
  if m < 0 {
    m = m + 12
    y = y - 1
  }
  self.view_year = y
  self.view_month = m + 1
}

///|
/// Select a calendar date and its corresponding UTC epoch seconds.
pub fn DatePicker::select(
  self : DatePicker,
  date : CalendarDate,
  utc_seconds : Int64,
) -> Unit {
  self.selected = date
  self.utc_seconds = utc_seconds
}

///|
/// Switch display timezone without mutating the underlying `utc_seconds`.
pub fn DatePicker::set_timezone(self : DatePicker, tz : TzOption) -> Unit {
  self.tz = tz
}

///|
/// Local epoch seconds computed by applying current timezone offset to UTC.
pub fn DatePicker::local_seconds(self : DatePicker) -> Int64 {
  self.utc_seconds + self.tz.offset_minutes.to_int64() * 60L
}

///|
/// Generate day numbers `1..=days_in_month` for the currently viewed month.
pub fn DatePicker::month_days(self : DatePicker) -> Array[Int32] {
  let n = days_in_month(self.view_year, self.view_month)
  let out : Array[Int32] = []
  for d in 1..<=n {
    out.push(d)
  }
  out
}
