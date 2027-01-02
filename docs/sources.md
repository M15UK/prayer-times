# Prayer time sources: research report

Researched 25 October 2026. Every claim links to where it came from. Anything not confirmed is marked **unconfirmed**.

## Verdict

| Place | Tier | Source | Can we use it? | Plan |
|---|---|---|---|---|
| London | 2 Authority (and ELM jama'ah) | London Unified Prayer Timetable API | Good fit: start times, jama'ah times and both Asr times. **Permission granted by email, 25 Oct 2026** (see below). | Our daily API job fetches it with the key kept secret. |
| Saudi Arabia (173 cities) | 2 Authority | Umm al-Qura Calendar (KACST) | **Permission granted by KACST, 25 Oct 2026**, to retrieve the times from the website automatically. | Yearly job reads every city's official table into our API, and the app is built with the same files. A labelled calculation (within 1 minute) is the fallback. |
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

- **Who:** "Developed and maintained by King Abdulaziz City for Science and Technology (KACST)". It's a registered government website ([ummulqura.org.sa](https://ummulqura.org.sa/en)).
- **Where the times come from**, from its FAQ: "The displayed prayer times are based on astronomical calculations according to Umm Al-Qura calendar standards used in Saudi Arabia." ([prayer times page](https://ummulqura.org.sa/en/prayer-times))
- **Export:** "you can export the displayed prayer times as PDF or CSV". That's ideal as test reference data.
- **Terms:** they cover use of the website only and say nothing about reuse in apps ([terms](https://ummulqura.org.sa/en/terms-and-conditions)). No API.
- **So:** the official times are themselves a calculation. If our calculation matches their export to the minute across a full year, we can honestly label it **"Umm al-Qura method (Saudi official standard)"** while still saying it was calculated on the phone.
- **Method:** Fajr 18.5°, Isha 90 minutes after Maghrib, **120 in Ramadan** (confirmed: 1 Ramadan 1447, 18 Feb 2026, Isha moves from Maghrib +90 to +120, and back on 1 Shawwal).
- **Checked against the whole official 2026 table for Riyadh** (25 October 2026), using the site's own Riyadh point, **24.67° N, 46.69° E** (from its `cities.json`):
  - **Every time is within 1 minute of the official one.** About 99% are exact since 2 January 2027 (Sunrise 365/365, Dhuhr and Asr 362, Maghrib and Isha 360, Fajr 357). Before, with the library's own rules, about 85% were.
  - That needs the official rounding: prayers **up** to the next minute, sunrise **down**. Rounding to the nearest minute matched only about 50%, with some 2-minute gaps.
  - **The official rules** (`lib/data/umm_al_qura.dart`), worked out on 2 January 2027 from the published times of all 173 cities alone, as their code isn't published for reuse: Fajr and Asr take the sun as it stands at midnight in Riyadh at the end of the day, where the library takes it at the time itself. And on one or two days of each lunar month, around the 4th, the table repeats the day before's sun (for example 21 and 22 February 2026; seen on the live site for 11 January 2027).
  - The last 1% are times within about a second of turning the minute. They go both ways.
  - **Hijri dates:** the `hijri` library matched the official date on all 365 days.
- **Decision (updated after KACST's permission, below):** Saudi times come from the **official Umm al-Qura tables** through our API, credited "Umm al-Qura Calendar". The app is built with the same tables, so it has them with no internet too (since 2 January 2027, after the user saw times 2 minutes off while offline). Our own calculation is only the fallback, for places far from every listed city and for later years with no internet, and it shows as **"Method: Umm al-Qura"** rather than as the official source, because it is not minute-exact.
- **To get exact official times:** ask KACST through the site's contact form for permission to republish its timetable through our API, as was done for London.
- **Permission:** we asked KACST, through the site's contact form, to use and republish the site's prayer times for app users, with the credit "Source: Umm al-Qura Calendar". KACST replied on 25 October 2026 giving permission, and said to retrieve the times automatically from the website (rather than through an API or a data file). Keep that email; it's our record of permission.
- **How we retrieve them:** `tool/fetch_umm_al_qura.dart`, run once a year by GitHub Actions.
  - A hidden Chrome opens each of the site's 173 cities (`/en/prayer-times/<city>`), chooses Gregorian and Year view, and reads the table, one city at a time with pauses.
  - Every row is checked: real date, matching weekday (so a wrong year is caught), 24-hour times in order, and a complete year.
  - The page heading must name the right city, because an unknown address silently shows Makkah instead.
- **Check, 25 October 2026:** the job's Riyadh 2026 table matched the one copied by hand from the site on 364 of 365 days. The one difference, 28 December Dhuhr (11:55 against 11:56), is the site's own calculation landing on a minute boundary: two different browsers round it differently. The job uses a current standard Chrome, like most visitors.
- **New address, 2 January 2027:** the site dropped the `www.` from its address, and the old one answers 404. The job uses the new one since then, tried on Riyadh and Al 'Is: the city list and every 2027 time are the same as our files.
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
| JAKIM (Malaysia) | 18° | 18° | Fajr: Malaysia's national council (MKI, 116th meeting, November 2019) moved Subuh to 18° ([Berita Harian, 2020](https://www.bharian.com.my/amp/rencana/komentar/2020/05/691723/bhplus)). Isha: fits JAKIM's own 2027 table (see the accuracy check below). |
| Sunni Endowment Office (Iraq) | 18° | 17° | Iraqi university studies use 18° and 17° for Baghdad ([University of Baghdad, 2022](https://ijs.uobaghdad.edu.iq/index.php/eijs/article/download/5782/2850/74818)); the Endowment's own angles: not found. |
| Traditional Turkish calendar | 19° | 17° | Fajr at 19° was Turkey's calendar method before 1983 ([Türkiye gazetesi](https://www.turkiyegazetesi.com.tr/yazarlar/prof-dr-ahmet-simsirgil/618288.aspx)). Both angles fit Türkiye Takvimi's own 2027 table, and since 31 December 2026 our version also moves every time by 7 to 11 minutes, as that table does (see the accuracy check below). |
| Kurdistan Region Ministry of Endowments | 16° | 13° | Not found. The ministry publishes an official timetable but not its angles ([Shafaq News, 2025](https://www.shafaq.com/ar/كوردســتانيات/ا-وقاف-كوردستان-تصدر-10-ا-رشادات-لتنظيم-العبادات-في-رمضان)). |
| Tatarstan Muftiate | 18° | 15° | Both fit the muftiate's own 2027 table while the nights are dark enough (see the accuracy check below). |
| Russian Federation Muftiate (DUM RF) | 18° | 15° | Both fit its own Moscow tables for 2026 (see the accuracy check below). |
| Chechen Republic Muftiate | 14.5° | 17° | Not found. |

The friend's app also adds a few minutes to some of these times. We left those out, because we could not tell with confidence which prayer each one belongs to. The minutes we do add come only from the organisations' own tables, compared below.

## Accuracy check against official times (31 December 2026)

What the app shows, or calculates, against the times each organisation publishes itself. The numbers are **official minus ours, in minutes**, so a plus means the official time is later than ours. "Lowest to highest" covers every day compared.

**Official timetables the app downloads**

* **London:** 396 days, 1 December 2026 to 31 December 2027, all twelve times a day, against [East London Mosque's own page](https://www.eastlondonmosque.org.uk/prayer-times). No differences.
* **Saudi Arabia, our files against the live site:** 1 and 2 January 2027 on [ummulqura.org.sa](https://ummulqura.org.sa/en), all 13 cities on its front page. No differences. On 2 January also the files the app downloads (all 173 cities, every day of 2027), what the app shows for those 13 cities, and the fallback in versions 1.1.0 and 1.2.0 (126,290 city days): all the same.
* **Saudi Arabia, official tables against our own calculation** (the fallback): all 173 cities, every day of 2026 and 2027, 126,290 city days. 99.2% of the 757,740 times are exact and none is more than 1 minute off (`test/built_in/official_saudi_times_test.dart`). With the library's own rules, until 2 January 2027, 85% were exact and the worst was 2 minutes off. It also holds in 2028, a year it was not made from: 99% exact in Riyadh and Al 'Is, and never more than 1 minute off. Isha moves to 120 minutes after Maghrib for the whole of Ramadan.

**Calculated methods**

| Method and place | Days | Fajr | Sunrise | Dhuhr | Asr | Maghrib | Isha |
|---|---|---|---|---|---|---|---|
| Singapore, [MUIS](https://data.gov.sg/datasets/d_834d4037a006fcf90d5793012bf67ba9/view) | 17 across 2027 | -1 to 0 | 0 to 2 | -1 to 1 | -1 to 1 | -1 to 2 | -1 to 1 |
| Turkey (Diyanet), [Istanbul](https://namazvakitleri.diyanet.gov.tr/tr-TR/9541/istanbul-icin-namaz-vakti) | 4 in January 2027 | -1 to 0 | 0 to 1 | -1 to 0 | -2 to -1 | -2 to -1 | -2 to -1 |
| Egypt, [Dar al Ifta](https://www.dar-alifta.org/ar/prayer), Cairo | 7 in December 2026 | -1 to 0 | 0 to 1 | -2 to -1 | -1 to 0 | -1 to 0 | -1 to 0 |
| Tatarstan, [Kazan, Agryz, Bugulma and Naberezhnye Chelny](https://dumrt.ru/ru/help-info/prayertime/), Hanafi Asr | 1,460, all of 2027 | -2 to 0, **5 days up to 15 early** | 0 to 1 | -1 to 1 | 0 to 2 | -1 to 1 | -1 to 1 |
| JAKIM, [Kuala Lumpur, Penang and Kota Kinabalu](https://www.e-solat.gov.my/) | 41 across 2027 | 0 to 1 | -1 to 1 | -1 to 1 | 0 to 2 | 0 to 2 | 0 to 2 |
| Indonesia, [Kemenag](https://bimasislam.kemenag.go.id/jadwal-sholat), Central Jakarta and Makassar | 16 in June and December 2026 | -1 to 0 | 0 to 1 | 0 | -1 to 0 | 0 to 1 | -1 to 0 |
| Tunisia, [INM times, shown by Tunisie Numérique](https://www.tunisienumerique.com/horaires-priere-monde/fr/tn/tunis/), Tunis and Sfax | 16 across the year | -2 to -1 | 0 to 1 | -1 to 0 | -2 to 1 | 0 to 1 | 0 to 1 |
| Russia (DUM RF), [Moscow](https://dumrf.ru/) | 48, March to August and December 2026 | -2 to 1 | -1 to 1 | -1 to 0 | -2 to 1 | -1 to 0 | -2 to 3 |
| Portugal, [Lisbon](https://irp.cdn-website.com/cce0f1db/files/uploaded/lisboa_2027.pdf), Porto and Castelo Branco | 6, January to April 2027 | -2 to 0 | 0 | 0 | -1 to 0 | 0 | 0 |
| Traditional Turkish calendar, [Türkiye Takvimi](https://www.turktakvim.com/index.php?link=yillikvakitler.php), Istanbul, Antalya and Erzurum | 65 across 2027 | -1 to 1 | -1 to 1 | -1 to 0 | -2 to 0 | -1 to 1 | -1 to 0 |
| The same, Berlin | 18 in 2026, not mid May to mid August | -3 to -2 | -2 to 0 | 1 to 2 | 1 to 3 | -1 to 2 | 1 to 2 |

* **Six methods were changed after the first check** (31 December 2026, the user's choice). The table shows them as they are now. Their angles were right, but the organisations also add fixed safety minutes that the calculation left out. These are the minutes added, on top of the angles:

| Method | Fajr | Sunrise | Dhuhr | Asr | Maghrib | Isha |
|---|---|---|---|---|---|---|
| Traditional Turkish calendar | -11 | -7 | +11 | +11 | +8 | +11 |
| Indonesia | +2 | -3 | +3 | +2 | +2 | +2 |
| Tunisia | | | +7 | | +2 | |
| Portugal | | | +5 | | +3 | +3 |
| Russia (DUM RF) | | -5 | +5 | | +5 | |
| JAKIM | | | +2 | | | |

* **Short summer nights in three methods** (31 December 2026). Beyond 48° the app normally keeps Fajr and Isha within a seventh of the night. The tables of DUM RF (Moscow), the Tatarstan Muftiate and Türkiye Takvimi (Berlin) do not: with that rule our Fajr was up to 86 minutes late in Moscow, 108 in Berlin and about 160 in Kazan. These methods now use their own rule there, and a high latitude rule the user picks still wins. The two Russian rules are ours, worked out from the tables, because we found no published ones.
  * **DUM RF:** Fajr is never before the last 30% of the night. Isha is never after the first 25% of it, which rises day by day to 30% through May, stays there in June and falls back through July. Found from 36 days of 2026 and then checked on 12 others in May and July, which it matched within 3 minutes. We have only seen Moscow's tables, for one year.
  * **Tatarstan:** on nights when the sun does not get 18° below the horizon (6 May to 8 August in Kazan), Fajr is 2 hours before sunrise and Isha 90 minutes after Maghrib. On the other nights the angles are used as they are.
  * On about five days a year in all the towns we compared, that table puts Fajr a few minutes before midnight (23:45 to 23:54). A day in the app starts at midnight, so it shows 00:00.
  * Where the twilight angle would put Isha after midnight (Paris in June, for example), the app goes back to the seventh of the night, so those places keep the old gap in spring and summer. DUM RF's rule falls back to the twilight angle first.
  * Türkiye Takvimi shows the same marked times (01:11 and 23:55) every day in Berlin from mid May to mid August. We do not copy those.
* **Portugal's table has two Isha columns**, 60 and 77 minutes after Maghrib. The method uses the second.
* **Dubai is not settled.** The [official page](https://www.iacad.gov.ae/en/prayer-times) said 31 December 2026 but its six times cannot be that day's (sunset is 23 minutes out). They fit 31 January, where our Dubai method is within 3 minutes. It looks like a fault on their page; check it again later.
* **"Automatic" now uses the country's own method** (31 December 2026, the user's choice), found from the phone's time zone: Egypt, Turkey (Diyanet), Singapore, Malaysia, Indonesia, Tunisia and western Russia (Moscow time). Before, it used the Muslim World League everywhere outside London and Saudi Arabia, which put Fajr about 8 minutes late in Cairo, Singapore and Jakarta, Maghrib 5 to 6 minutes early in Istanbul, and Isha 15 minutes late in Moscow and Kazan. The new times are closer to the official ones in every one of these places.
  * Within 250 km of Kazan it uses the Tatarstan Muftiate's method, which has the same angles as DUM RF but its own summer rule and no added minutes.
  * Moscow time also covers Chechnya, where we found no official times, and Dagestan, where we have not looked, so we do not know which method fits there.
  * Portugal stays on the Muslim World League. Its Isha is a fixed 77 minutes after Maghrib, about half an hour earlier than the League's in summer, and we have not seen a summer day of its table.
  * Everywhere else stays on the Muslim World League until its official times are compared.
* **No official times found or readable:** Iraq's Sunni Endowment, Kurdistan and Chechnya (still not confirmed), and Algeria, France, Jordan, Kuwait, Morocco, Pakistan and Qatar. Morocco's ministry site refused the page, and Jordan's and Kuwait's did not answer.
* **Clock changes in 2027:** London, Paris, Cairo, New York and Sydney move by one hour on the right days. Morocco no longer changes its clocks: it moved to GMT for good on [20 September 2026](https://time.is/time_zone_news/morocco_changes_time_zone_to_permanent_gmt), and the app's time zone data has that.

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
- **Decision:** the calculated default is Muslim World League with Seventh of the Night (since 31 December 2026 only where the country's own method is not known, see the accuracy check above), with a setting to change it. Official timetables always win, and they handle summer in their own way.
- **Measured limits (25 October 2026), checking every day of 2026:**
  - Calculated times work all year up to about 60° latitude. That covers all of the UK, including Lerwick at 60.15°, plus Oslo, Bergen and Helsinki.
  - From about 61° (Anchorage, Trondheim, Reykjavik), Isha falls after midnight in early summer. The app refuses to calculate there, and anywhere inside the polar circles, rather than show impossible times.
  - The library's rule only checked northern latitudes; we use the distance from the equator, so the far south (e.g. Ushuaia) gets the same treatment.
- **Time zone names:** phones report names like "Europe/Oslo", which the newest time zone database keeps only as aliases. The app loads the dataset that includes aliases (`latest_all`).

## Hijri date

- Umm al-Qura is a computed calendar. Communities that rely on moon sighting can differ by 1 to 3 days around Ramadan and Dhu al-Hijjah ([van Gent](https://webspace.science.uu.nl/~gent0113/islam/ummalqura_introduction.htm)).
- [`hijri`](https://pub.dev/packages/hijri) 3.0.1 converts to Umm al-Qura, but its algorithm is **unconfirmed**. Test value from the official site: **25 Oct 2026 = 14 Jumada al-Ula 1448**.
- **Decision (31 December 2026, replaces the earlier ±1 day setting):** the Hijri dates follow Umm al-Qura only, with no setting for moon sighting.
- **Limit:** the Calendar tab only turns between the months checked below, Rajab 1446 to Safar 1451 (1 January 2025 to 12 July 2029). Move the last month on (`lib/data/hijri_month.dart`) after the re-check.
- **Checked on 25 October 2026:** `hijri` uses a lookup table of Umm al-Qura month starts (1356–1500 AH), not a formula.
  - It agrees with Java's built-in Umm al-Qura calendar on **every day from January 2025 to July 2029**, and with the official site for today.
  - It disagrees on one month in December 2024 and on several months from August 2029. Which side is right there is **unconfirmed**, so re-check against ummulqura.org.sa before 2029.
  - Its Arabic month names contain spelling mistakes (e.g. "جمادى الأول"). The app takes only the day, month and year numbers from it and uses its own month names.
