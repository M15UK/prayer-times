---
version: 1
slug: "lib-screens-times-tab-dart"
primary_target: "lib/screens/times_tab.dart"
related_targets: ["lib/screens/app_theme.dart","lib/screens/next_prayer_card.dart","lib/screens/display_screen.dart","lib/screens/home_screen.dart"]
---

# Times tab

Scope: the Times tab and the app-wide styles it sets (colours, surfaces, type sizes). Mode: Operate. Platform: Android (Flutter), Material 3 controls.
Audience and job: any Sunni Muslim glancing before a prayer; sees how long until the next prayer, then why to trust it, then today's list.
Constraints: keep every feature and every word; English uses the phone's font, Arabic uses Readex Pro; light and dark designed equally; Arabic right to left; the Wallpaper colours option stays; no lines between prayer rows; widgets follow after the app is approved on the phone. The user ruled out loud or flashy and cold, techy dashboards.
Chosen: two styles the user switches between in Settings, Display, Style: Sky (default) and Warm; Wallpaper colours stays as a third choice with Warm's cards in the phone's own colours (Warm where the phone gives none).
Unresolved: widget colours (next step, after approval).

## Direction contract

THESIS: Sky: the screen wears the colour of the sky at the current prayer, the same sky that sets the times; it refuses the boxed coloured card on a dark page. Warm: a calm, plain app where colour only marks what you can tap; it refuses decoration.

OWN-WORLD: Sky: one full-bleed field per part of the day (night #1F2547, Fajr #3D5A8A, morning #4A7598, Dhuhr #2F62A0, Asr #7E6033, Maghrib #9A4632, Isha #3A2F5E; darker twins in dark theme; white text 4.5:1 or better on every one) ending in a thin horizon line, then a quiet neutral ground (#F3F6F9 / #0E121A). Warm: ground #F3F1EE / #141312, white or #1F1E1C cards with large radii, one action green #0F7A62 / #4FBF9F, ink text. Both: light-weight large tabular countdown, passed prayers in lighter ink, next prayer on a soft tinted pill.

STORY: open, read "Asr in 1:14:38", see the source under it, scan today's list with the next prayer marked, close.

FIRST VIEWPORT: Sky: the field runs from the top edge to about 38% of the screen and holds the three tab buttons and the centred countdown; below, on the ground, the place with its source under it, the date with the tune button, then the rows. Warm: tab buttons on the ground, then card one (label and countdown), then card two (the place with its source, the date with the tune button, the rows).

FORM: user-pinned pair, quoted: "both 2 and 3 looks good So let's just put them both and in settings the person can choose between them." Sky is position 1 of the grounded list (the pick); Warm is the dealt challenger digital-design-canon-warm-consumer-app-surface. seed:a04c3e179df75177. Signature moves: Sky crossfades its field at each prayer time (instant when animations are off); Warm keeps colour for tappable things only.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
