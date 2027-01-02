# Prayer Times

**Get the Android app: https://github.com/M15UK/prayer-times/releases/latest**

A free prayer times app for every country, in English and Arabic. It uses the official timetable
where one exists, such as London and Saudi Arabia, and works the times out carefully everywhere
else. There are no accounts, ads or tracking.

It is still being tested, so please tell me if something looks wrong.

## What it does

* **Official times:** today's five prayers and sunrise, from the source each place trusts.
  * London: the London Unified Prayer Timetable, with jama'ah times
  * Saudi Arabia: the Umm al Qura Calendar, for all 173 cities
  * Anywhere else: worked out on your phone, and the app names the method it used. Egypt, Turkey,
    Singapore, Malaysia, Indonesia, Tunisia and western Russia use their own country's method
* **Times:** a big countdown to the next prayer, then today's times in one clear list.
  * The Hijri and Gregorian dates
  * Extra times you can switch on: Imsak, the end of Suhoor, the forbidden times, midnight and
    the last third of the night
* **Qibla:** a compass that points you to the Qibla, with the distance to Makkah.
  * Your phone buzzes once when you face it
  * The app warns you when metal nearby is pulling the compass
* **Calendar:** the whole Hijri month, with the times of any day you tap.
  * Ramadan and both Eids are marked in gold
  * A timetable of the whole month
* **Alerts:** a card for each prayer.
  * Sound, silent or off, with a reminder up to 45 minutes before
  * Snooze, Do Not Disturb at prayer, and a full screen alert that closes itself after a minute
  * The prayer's name in Arabic calligraphy, over a painting of that prayer's sky
* **Calculation:** 27 methods, or your own angles.
  * Standard or Hanafi Asr, rules for places far north, and changes of a few minutes
* **Styles:** four paintings to choose from: Valley, Riyadh, Al Ghat and Al Ghat road.
* **Widgets:** twenty for your home screen, such as the next prayer, the day's times, the path of
  the sun and the Hijri month, and two small ones for the lock screen of a Samsung phone.
  * A timer counts down to the next prayer, and up for the first half hour after each one
  * Fourteen of them can stand on glass, a painting, white, nothing at all, or a colour you pick
  * You choose what each one shows and how large its text is, and every copy keeps its own look
* **Extras:** saved timetables so it works offline, and a reminder when a newer version is out.

## Results

I checked the Saudi times against the official Umm al Qura website, for Riyadh, every day of 2026:

| What I checked | Result |
| :-- | :-- |
| **The official times our yearly job collects** | **364 of 365 days the same** |
| The app's own Umm al Qura calculation | Every time within 1 minute, about 99% exact |
| The Hijri dates | All 365 days the same |

The one different day, 28 December, is a time the website itself shows differently in different
browsers.

On 31 December 2026 I also compared the app with other official times:

| Where | Result |
| :-- | :-- |
| **London, every day until the end of 2027** | **No differences** |
| Singapore, Malaysia, Indonesia, Egypt, Tunisia and Istanbul, on 4 to 41 days each | Within 2 minutes |
| Moscow, on 48 days | Within 3 minutes |
| Kazan and three towns near it, every day of 2027 | Within 2 minutes, but Fajr is up to 15 minutes late on about five summer days |

## How it works

1. Every day, a job on GitHub fetches the London timetable, checks it and publishes it as small
   files. Once a year, another job reads each Saudi city's official table.
2. The app downloads the file for your place and keeps a copy, so it works offline. The official
   times of every Saudi city, for 2026 and 2027, are also built into the app.
3. Anywhere else, it works the times out on the phone with a well known calculation library. In
   Saudi Arabia it follows the same rules as the official timetable.
4. Alerts, Do Not Disturb and the widgets are all set on the phone itself.

Your exact location stays on your phone. The
[privacy page](docs/privacy.md) lists the few
things the app asks the internet for.

## Install it on your phone

1. Open the [download page](https://github.com/M15UK/prayer-times/releases/latest) on your phone and
   tap **PrayerTimes.apk**.
2. Open the file when it finishes downloading.
3. Allow your browser to install apps if your phone asks, then tap **Install**.
4. Open the app, choose your place, and allow notifications and alarms so the alerts come on time.

You need Android 7 or newer. The app tells you when there is a new version, and you can install it
over the old one without losing your settings.

## Plan

1. iPhone app
2. A full adhan for the alerts

## Built with

Flutter and Dart (the app) · Kotlin (Android alerts and widgets) · adhan_dart (calculations) ·
GitHub Actions and GitHub Pages (the daily timetables)

## Run it on your computer

You need Flutter 3.47 or newer, and an Android phone or emulator.

```bash
flutter pub get   # downloads the packages
flutter run       # starts the app on your phone
flutter test      # runs all the tests
```

## Sources

* [London Unified Prayer Timetable](https://www.londonprayertimes.com/) (East London Mosque)
* [Umm al Qura Calendar](https://ummulqura.org.sa/en) by KACST
* How every time is checked is written up in [docs/sources.md](docs/sources.md)

## Limits

* Official times cover London and Saudi Arabia only so far. Everywhere else they are calculated.
* In northern Europe, calculated Fajr and Isha can differ from your mosque's in spring and summer.
* Seven of the methods use angles their organisations haven't published. The app says so next to
  each one.
* How long Imsak and the forbidden times last are scholars' estimates, so the app marks them as
  worked out.
* The Qibla tab needs a phone with a compass, and it can be wrong inside some buildings.
* Alerts use the phone's normal sound for now. A full adhan is planned.
* Android only for now, and tested on one phone (a Samsung Galaxy).

## Credits

* [adhan_dart](https://pub.dev/packages/adhan_dart) (MIT) for working out prayer times.
* [hijri](https://pub.dev/packages/hijri) (BSD 2 Clause) for Hijri dates.
* [Readex Pro](https://github.com/ThomasJockin/readexpro) (SIL Open Font License) for the Arabic text and numbers.
* [Aref Ruqaa](https://github.com/google/fonts/tree/main/ofl/arefruqaa) (SIL Open Font License) for
  the calligraphy.
* [Material Symbols](https://github.com/google/material-design-icons) (Apache License 2.0) for the
  prayer icons on the widgets.

Not connected to East London Mosque or KACST.
