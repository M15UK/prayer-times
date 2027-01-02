# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Any Sunni Muslim, in any country, who wants one prayer times app they can trust. They open it for a quick look before each prayer, often in the dark at Fajr and Isha, and they want their local official times without switching apps when they travel.

## Product Purpose

Show today's prayer times and how long until the next prayer, taken from the official source wherever one exists. Success is a user who stops checking a second app or the mosque's sheet to confirm the times.

## Positioning

Official timetables first, calculation last, and the source is always named. The order is: the selected mosque's timetable, then the country's recognised authority (Umm al-Qura for Saudi Arabia), then a calculation method chosen automatically by country, shown by its name ("Method: Muslim World League") rather than as a source. Calculated times are never shown as official.

## Operating Context

* A quick glance, often one handed and in a dark room, a few minutes before a prayer.
* Home-screen widgets carry the same times without opening the app.
* Alerts and the adhan arrive at each prayer time; the user may be asleep (Fajr) or at work.
* Works offline from cached timetables.

## Capabilities and Constraints

* Five tabs: Times, Qibla, Calendar, Alerts, Settings.
* Calendar tab: the Hijri month (Umm al-Qura) with the chosen day's times under it, and the month's whole timetable from the button beside its name. Only the start of Ramadan and both Eids are marked.
* Widgets page (Settings, Android only): the copies already on the home screen, then every widget that can be added, each as it looks now. A tap opens its editor: which parts it shows (timer, line, times, date, city), what it stands on (glass with a level from clear to white, the prayer's own picture, one of the paintings, dark glass, white, clear or a colour of one's own), how large its text is, and the button that adds it to the home screen. Each copy keeps its own choices; touching and holding it on the home screen opens the same editor. The first six widgets keep their own look, and only their text size can be changed.
* Widget timers: one on a widget, always naming its prayer. It counts down to the next prayer, and up for the first 30 minutes after one starts. The first six only count down.
* Two widgets for Samsung's lock screen, added there. Once added, they are on the Widgets page too, with their text size.
* Times tab: a countdown to the next prayer ("Fajr in 4:58:22"), then where the times come from, then today's list with start and end times and jama'ah times where the mosque publishes them, plus optional extra times (midnight, last third and others) the user can show or hide.
* Sunni methods only. The method is chosen automatically by country; the user can change it, the Asr school (Shafi'i or Hanafi), the high-latitude rule and minute adjustments.
* Android first, built in Flutter. iOS later.
* English and Arabic, UK spelling.
* Privacy: the exact location never leaves the phone; nothing is collected.

## Brand Commitments

* Source credits keep the exact wording agreed with each source: "Source: London Unified Prayer Timetable (East London Mosque)" and "Source: Umm al-Qura Calendar".
* The organisations' logos are their trademarks; do not use them without permission.
* Arabic lettering uses Readex Pro. English uses the phone's own font.
* Every style is a painting behind the Times, Qibla and Calendar tabs, never a plain colour.
* Every design keeps: light and dark themes designed equally; home-screen widgets that use the same colours as the app; right-to-left Arabic given the same care as English.

## Evidence on Hand

* Written permission from London Unified Prayer Timetable and from KACST (Umm al-Qura, retrieval from ummulqura.org.sa only). Details in docs/sources.md.
* Midnight and last-third times checked against the user's own calculator on three nights.
* No user numbers, reviews or store ratings exist yet; do not invent any.

## Product Principles

1. The next prayer comes first, then why you can trust it.
2. Name the source every time; never dress a calculation up as official.
3. One glance is enough: no explanations the user did not ask for.
4. Equal in both languages and both themes.

## Accessibility & Inclusion

* Follows the phone's font size and Bold Text settings; rows stack instead of clipping at large text.
* Screen-reader labels on the countdown and every time.
* Full right-to-left layout in Arabic.
