# Prayer Times

**Status: the Android app is being tested. Next up is the Qibla compass.**

One prayer times app that gets it right in London and Saudi Arabia. It takes its times from the
official timetables there, so they match what the mosques use. Everywhere else it works the times
out on your phone and always says so.

## What it does

* **Official times:** today's five prayers and sunrise, from the source each place trusts.
  * London: the London Unified Prayer Timetable, with jama'ah times
  * Saudi Arabia: the Umm al Qura Calendar, for all 173 cities
  * Anywhere else: worked out on your phone and labelled "Calculated"
* **Times:** the prayer now, the next one with a countdown, and each prayer from start to end.
  * The Hijri and Gregorian dates
  * Extra times you can switch on: Imsak, the end of Suhoor, the forbidden times and the last
    third of the night
* **Alerts:** a card for each prayer.
  * Sound, silent or off, with a reminder up to 45 minutes before
  * Snooze, Do Not Disturb at prayer, and a full screen alert
* **Calculation:** 27 methods, or your own angles.
  * Standard or Hanafi Asr, rules for places far north, and changes of a few minutes
* **Extras:** home screen widgets, saved timetables so it works offline, and English and Arabic.

## Results

I checked the Saudi times against the official Umm al Qura website, for Riyadh, every day of 2026:

| What I checked | Result |
| :-- | :-- |
| **The official times our yearly job collects** | **364 of 365 days the same** |
| The app's own Umm al Qura calculation | Every time within 1 minute, about 85% exact |
| The Hijri dates | All 365 days the same |

The one different day, 28 December, is a time the website itself shows differently in different
browsers.

## How it works

1. Every day, a job on GitHub fetches the London timetable, checks it and publishes it as small
   files. Once a year, another job reads each Saudi city's official table.
2. The app downloads the file for your place and keeps a copy, so it works offline.
3. Anywhere else, it works the times out on the phone with a well known calculation library.
4. Alerts, Do Not Disturb and the widgets are all set on the phone itself.

Your location stays on your phone, and there are no accounts, ads or tracking.

## Plan

1. Qibla compass
2. Hijri calendar and a monthly timetable
3. More home screen widgets
4. Sundial
5. A full accuracy check against the official timetables
6. iPhone app, app icon and release

## Built with

Flutter and Dart (the app) · Kotlin (Android alerts and widgets) · adhan_dart (calculations) ·
GitHub Actions and GitHub Pages (the daily timetables)

## Run it on your computer

You need Flutter 3.47 or newer, and an Android phone or emulator.

```bash
flutter pub get   # downloads the packages
flutter run       # starts the app on your phone
flutter test      # runs the 378 tests
```

## Sources

* [London Unified Prayer Timetable](https://www.londonprayertimes.com/) (East London Mosque), used
  with their permission
* [Umm al Qura Calendar](https://www.ummulqura.org.sa/en) by KACST, used with KACST's permission
* Where every time comes from, and every check, is written up in [docs/sources.md](docs/sources.md)

## Limits

* Official times cover London and Saudi Arabia only so far. Everywhere else they are calculated.
* Seven of the methods use angles their organisations haven't published. The app says so next to
  each one.
* How long Imsak and the forbidden times last are scholars' estimates, so the app marks them as
  worked out.
* Alerts use the phone's normal sound for now. A full adhan waits for permission to use the
  recordings.
* Android only for now, and tested on one phone (a Samsung Galaxy).

## Credits

* [adhan_dart](https://pub.dev/packages/adhan_dart) (MIT) for working out prayer times.
* [hijri](https://pub.dev/packages/hijri) (BSD 2 Clause) for Hijri dates.
* [Readex Pro](https://github.com/ThomasJockin/readexpro) (SIL Open Font License) for the lettering in English and Arabic.

Not connected to East London Mosque or KACST.
