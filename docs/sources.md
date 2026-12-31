# Prayer time sources: research report

Researched 25 October 2026. Every claim links to where it came from. Anything not confirmed is marked **unconfirmed**.

## Verdict

| Place | Tier | Source | Can we use it? | Plan |
|---|---|---|---|---|
| London | 2 Authority (and ELM jama'ah) | London Unified Prayer Timetable API | Good fit: start times, jama'ah times and both Asr times. **Permission granted by email, 25 Oct 2026** (see below). | Our daily API job fetches it with the key kept secret. |
| Saudi Arabia (173 cities) | 2 Authority | Umm al-Qura Calendar (KACST) | **Permission granted by KACST, 25 Oct 2026**, to retrieve the times from the website automatically. | Yearly job reads every city's official table into our API. A labelled calculation (within 1 minute) is the fallback. |
| Any mosque | 1 Mosque | Mawaqit, Masjidbox, MyMasjid | No public API for any of them. | Only mosques that give us permission and a feed. |
| Everywhere else | 3 Calculated | `adhan_dart` library (MIT) | Yes | Shown as "Method: <name>", never as a source. |

## London: London Unified Prayer Timetable

- **What it is:** a shared timetable used by East London Mosque, London Central Mosque, Croydon ICT and others. "Times sourced from East London Mosque. We publish the official timetable without modification." Jama'ah times "reflect East London Mosque." ([site](https://www.londonprayertimes.com/))
- **API:** `GET https://www.londonprayertimes.com/api/times/?format=json&key=...`, with optional `date`, `year`, `month`, `city=london` and `24hours=true`. One date or a whole month per call. You request a key through a form, and they reply "normally within 4 hours" ([API page](https://www.londonprayertimes.com/api/)).
- **Response fields**, from the documented sample: `fajr`, `fajr_jamat`, `sunrise`, `dhuhr`, `dhuhr_jamat`, `asr`, `asr_2`, `asr_jamat`, `magrib` (spelt that way), `magrib_jamat`, `isha`, `isha_jamat`. So **jama'ah times and both Asr times are included**.
- **Confirmed with the real 2026 data** (fetched 25 October 2026, all 365 days passed our checks):
  - `asr` (Shafi'i) is earlier than `asr_2` (Hanafi) on every day.
  - Times are local clock times: Dhuhr jumps 12:11 → 13:10 on 29 March and 12:50 → 11:50 on 25 October.
  - Isha never passes midnight. The latest Isha is 22:45 and the latest Isha jama'ah is 23:00 (summer).
  - A year that isn't published yet (2027) returns an empty `times`.
  - The API returned HTTP 500 once, and the same request worked when repeated.
- **Things to watch:**
  - Always send `24hours=true`. Without it, times come back in 12-hour format with no am/pm (e.g. `"dhuhr":"01:10"`).
  - The sample values are placeholders. The "2026-10-25" sample shows July times, so don't use them as test data.
  - There's no Hijri date in the response.
  - Times are added a year at a time ("2025 times added (24th Oct 2024)"). Next year's times may not exist until late October, so dates beyond the published data fall back to labelled calculated times.
- **Terms:** no terms page; the site only links Privacy and Contact. No licence, redistribution or attribution clause. "© London Unified Prayer Times." Contact: londonprayertimes@gmail.com.
- **Permission:** we asked by email to fetch the timetable daily through our own API job, republish it in our format for app users, cache it offline and credit it as "Source: London Unified Prayer Timetable (East London Mosque)". They replied on 25 October 2026 that it's okay to use. Keep that email; it's our record of permission.
- **Rejected:** the community library [`london-unified-prayer-times`](https://github.com/sshaikh/london_unified_prayer_times) reads the website's HTML. That's scraping, so we won't use it.

## Saudi Arabia: Umm al-Qura Calendar

- **Who:** "Developed and maintained by King Abdulaziz City for Science and Technology (KACST)". It's a registered government website ([ummulqura.org.sa](https://www.ummulqura.org.sa/en)).
- **Where the times come from**, from its FAQ: "The displayed prayer times are based on astronomical calculations according to Umm Al-Qura calendar standards used in Saudi Arabia." ([prayer times page](https://www.ummulqura.org.sa/en/prayer-times))
- **Export:** "you can export the displayed prayer times as PDF or CSV". That's ideal as test reference data.
- **Terms:** they cover use of the website only and say nothing about reuse in apps ([terms](https://www.ummulqura.org.sa/en/terms-and-conditions)). No API.
- **So:** the official times are themselves a calculation. If our calculation matches their export to the minute across a full year, we can honestly label it **"Umm al-Qura method (Saudi official standard)"** while still saying it was calculated on the phone.
- **Method:** Fajr 18.5°, Isha 90 minutes after Maghrib, **120 in Ramadan** (confirmed: 1 Ramadan 1447, 18 Feb 2026, Isha moves from Maghrib +90 to +120, and back on 1 Shawwal).
- **Checked against the whole official 2026 table for Riyadh** (25 October 2026), using the site's own Riyadh point, **24.67° N, 46.69° E** (from its `cities.json`):
  - **Every time is within 1 minute of the official one.** About 85% are exact (Dhuhr 356/365, Sunrise 346, Maghrib and Isha 342, Asr 260, Fajr 205).
  - That needs the official rounding: prayers **up** to the next minute, sunrise **down**. Rounding to the nearest minute matched only about 50%, with some 2-minute gaps.
  - The remaining ±1 minute (mostly Fajr and Asr) goes both ways, so their astronomical code differs slightly. It isn't published for reuse, so we don't copy it.
  - **Hijri dates:** the `hijri` library matched the official date on all 365 days.
- **Decision (updated after KACST's permission, below):** Saudi times come from the **official Umm al-Qura tables** through our API, credited "Umm al-Qura Calendar". Our own calculation is only the fallback, and it shows as **"Method: Umm al-Qura"** rather than as the official source, because it is not minute-exact.
- **To get exact official times:** ask KACST through the site's contact form for permission to republish its timetable through our API, as was done for London.
- **Permission:** we asked KACST, through the site's contact form, to use and republish the site's prayer times for app users, with the credit "Source: Umm al-Qura Calendar". KACST replied on 25 October 2026 giving permission, and said to retrieve the times automatically from the website (rather than through an API or a data file). Keep that email; it's our record of permission.
- **How we retrieve them:** `tool/fetch_umm_al_qura.dart`, run once a year by GitHub Actions.
  - A hidden Chrome opens each of the site's 173 cities (`/en/prayer-times/<city>`), chooses Gregorian and Year view, and reads the table, one city at a time with pauses.
  - Every row is checked: real date, matching weekday (so a wrong year is caught), 24-hour times in order, and a complete year.
  - The page heading must name the right city, because an unknown address silently shows Makkah instead.
- **Check, 25 October 2026:** the job's Riyadh 2026 table matched the one copied by hand from the site on 364 of 365 days. The one difference, 28 December Dhuhr (11:55 against 11:56), is the site's own calculation landing on a minute boundary: two different browsers round it differently. The job uses a current standard Chrome, like most visitors.
- **Jama'ah (iqamah):** no official nationwide schedule found. The rules found were local or temporary: Makkah during Hajj ([Bernama](https://www.bernama.com/en/news.php?id=2559338)), Ramadan Fajr and Isha ([Gulf News](https://gulfnews.com/world/gulf/saudi/saudi-arabia-orders-reduction-of-adhan-iqama-gap-to-10-minutes-for-fajr-and-isha-prayers-in-ramadan-1.94712564)). **Decision: Saudi times show the start (adhan) time only.**

## Mosque platforms

| Platform | Finding | Usable? |
|---|---|---|
| Mawaqit | "Our API is currently private and not publicly available." ([help](https://help.mawaqit.net/en/articles/11991838-can-i-use-your-api)). An [unofficial wrapper](https://github.com/Minemobs/mawaqit-api) exists. | No. The wrapper is unofficial, so it's rejected. |
| Masjidbox | "Masjidbox doesn't offer a public API for prayer times." Mosques can share an iCal link or export CSV ([support](https://support.masjidbox.com/does-masjidbox-have-a-public-api-for-prayer-times-sfnfd)). | Only if a mosque gives us its link and permission. |
| MyMasjid | No developer documentation found. | No |
| Smart Masjid | Per-mosque API key, seen only in a [WordPress plugin listing](https://fair.pm/packages/plugins/smart-masjid-prayer-timings/). **Unconfirmed.** | Only if a mosque opts in. |

**Decision:** in version 1, mosque selection lists only mosques that have permission behind them. East London Mosque (through the unified timetable) is the first. Others are added when a mosque opts in, which is a process with them, not new code.

## Calculation library

- [`adhan_dart`](https://pub.dev/packages/adhan_dart) 2.0.1: a port of the Adhan JavaScript library, MIT licence, published 5 months ago, 160 pub points. It supports Umm al-Qura, Muslim World League, Moonsighting Committee and more, Shafi'i and Hanafi Asr, and three high-latitude rules.
- Not chosen: [`adhan`](https://pub.dev/packages/adhan), last published about 3 years ago.
- The app offers the library's Sunni methods only. Its two Shia methods (Tehran and Jafari) were removed on 2 December 2026, at the user's request.

## Methods whose angles are not confirmed (2 December 2026)

The user asked for the extra methods a friend's prayer app offers. The friend agreed that we may study his app's code to learn from it, and the angles below are the ones it uses. We searched for each organisation's own published angles and could not find them, so the method list labels these **"Angles not confirmed by the organisation"**. None of the friend's code, text, icons or logos is used.

| Method | Fajr | Isha | What we could check |
|---|---|---|---|
| JAKIM (Malaysia) | 18° | 18° | Fajr: Malaysia's national council (MKI, 116th meeting, November 2019) moved Subuh to 18° ([Berita Harian, 2020](https://www.bharian.com.my/amp/rencana/komentar/2020/05/691723/bhplus)). Isha: not found. |
| Sunni Endowment Office (Iraq) | 18° | 17° | Iraqi university studies use 18° and 17° for Baghdad ([University of Baghdad, 2022](https://ijs.uobaghdad.edu.iq/index.php/eijs/article/download/5782/2850/74818)); the Endowment's own angles: not found. |
| Traditional Turkish calendar | 19° | 17° | Fajr at 19° was Turkey's calendar method before 1983 ([Türkiye gazetesi](https://www.turkiyegazetesi.com.tr/yazarlar/prof-dr-ahmet-simsirgil/618288.aspx)). Isha: not found. |
| Kurdistan Region Ministry of Endowments | 16° | 13° | Not found. The ministry publishes an official timetable but not its angles ([Shafaq News, 2025](https://www.shafaq.com/ar/كوردســتانيات/ا-وقاف-كوردستان-تصدر-10-ا-رشادات-لتنظيم-العبادات-في-رمضان)). |
| Tatarstan Muftiate | 18° | 15° | Not found. |
| Russian Federation Muftiate (DUM RF) | 18° | 15° | Not found. |
| Chechen Republic Muftiate | 14.5° | 17° | Not found. |

The friend's app also adds a few minutes to some of these times. We left those out, because we could not tell with confidence which prayer each one belongs to.

## Midnight and the last third of the night (2 December 2026)

The app splits the night from Maghrib to the next Fajr, by the real hours (so a clock change in the night is counted right). Midnight is halfway, and the last third starts two thirds of the way through. Both drop the seconds.

This matches the night calculator the user relies on, [th22-7d79b.firebaseapp.com](https://th22-7d79b.firebaseapp.com/) ("حساب الثلث الاخير من الليل"), which also takes Maghrib and Fajr. Checked on 2 December 2026:

| Maghrib | Fajr | Midnight | Last third |
|---|---|---|---|
| 15:58 | 06:01 | 22:59 | 01:20 |
| 17:19 | 04:39 | 22:59 | 00:52 |
| 16:50 | 05:05 | 22:57 | 01:00 |

The app used to round the last third up (00:53 in the second row); it now drops the seconds like the calculator, so the two always agree.

## UK summer Fajr and Isha (calculated times only)

- **There is no single agreed UK standard.** Methods in use include one-seventh of the night ([Salahtimes](https://www.salahtimes.com/faq/latitude), its UK default), a fixed 65 minutes for Isha ([SeekersGuidance](https://seekersguidance.org/answers/hanafi-fiqh/what-are-the-alternative-methods-to-isha-time-in-high-latitudes-when-isha-prayer-does-not-come-in/)), and others.
- `adhan_dart`'s own `recommended()` rule picks **Seventh of the Night above 48°** latitude.
- **Decision:** the calculated default is Muslim World League with Seventh of the Night, with a setting to change it. Official timetables always win, and they handle summer in their own way.
- **Measured limits (25 October 2026), checking every day of 2026:**
  - Calculated times work all year up to about 60° latitude. That covers all of the UK, including Lerwick at 60.15°, plus Oslo, Bergen and Helsinki.
  - From about 61° (Anchorage, Trondheim, Reykjavik), Isha falls after midnight in early summer. The app refuses to calculate there, and anywhere inside the polar circles, rather than show impossible times.
  - The library's rule only checked northern latitudes; we use the distance from the equator, so the far south (e.g. Ushuaia) gets the same treatment.
- **Time zone names:** phones report names like "Europe/Oslo", which the newest time zone database keeps only as aliases. The app loads the dataset that includes aliases (`latest_all`).

## Hijri date

- Umm al-Qura is a computed calendar. Communities that rely on moon sighting can differ by 1 to 3 days around Ramadan and Dhu al-Hijjah ([van Gent](https://webspace.science.uu.nl/~gent0113/islam/ummalqura_introduction.htm)).
- [`hijri`](https://pub.dev/packages/hijri) 3.0.1 converts to Umm al-Qura, but its algorithm is **unconfirmed**. Test value from the official site: **25 Oct 2026 = 14 Jumada al-Ula 1448**.
- **Decision:** show "Umm al-Qura" next to the Hijri date, with a ±1 day setting for UK users who follow moon sighting.
- **Checked on 25 October 2026:** `hijri` uses a lookup table of Umm al-Qura month starts (1356–1500 AH), not a formula.
  - It agrees with Java's built-in Umm al-Qura calendar on **every day from January 2025 to July 2029**, and with the official site for today.
  - It disagrees on one month in December 2024 and on several months from August 2029. Which side is right there is **unconfirmed**, so re-check against ummulqura.org.sa before 2029.
  - Its Arabic month names contain spelling mistakes (e.g. "جمادى الأول"). The app takes only the day, month and year numbers from it and uses its own month names.
