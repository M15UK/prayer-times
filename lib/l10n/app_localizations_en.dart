// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Prayer Times';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get startHeader => 'Start';

  @override
  String get jamaahHeader => 'Jama\'ah';

  @override
  String get settings => 'Settings';

  @override
  String get location => 'Location';

  @override
  String get yourLocation => 'Your location';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get useMyLocationHint =>
      'Official or calculated times for where you are, as set in Prayer calculation';

  @override
  String get searchPlaces => 'Search for a city or mosque';

  @override
  String get noPlacesFound => 'No places match';

  @override
  String get choosePlace => 'Choose a place';

  @override
  String get locationUnavailable =>
      'Couldn\'t find your location. Allow location access, or choose a place.';

  @override
  String get calculationUnavailable =>
      'Prayer times can\'t be calculated for where you are with these settings (for example, very near the poles, or with Isha after midnight). Please choose a place, or change Prayer calculation in Settings.';

  @override
  String get loadingTimes => 'Loading prayer times';

  @override
  String get hanafiNotPublished =>
      'This timetable only publishes the standard Asr time.';

  @override
  String get sourceUmmAlQura => 'Umm al-Qura Calendar';

  @override
  String get language => 'Language';

  @override
  String get languagePhone => 'Phone\'s language';

  @override
  String get asrTime => 'Asr time';

  @override
  String get asrStandard => 'Standard (Shafi\'i, Maliki, Hanbali)';

  @override
  String get asrStandardHint => 'The earlier Asr time';

  @override
  String get asrHanafiOption => 'Hanafi';

  @override
  String get asrHanafiHint => 'The later Asr time';

  @override
  String nextPrayerIn(String prayer, String countdown) {
    return '$prayer in $countdown';
  }

  @override
  String source(String name) {
    return 'Source: $name';
  }

  @override
  String calculatedWith(String method) {
    return 'Calculated on this phone ($method method)';
  }

  @override
  String methodName(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'algerian': 'Algerian',
      'chechnya': 'Chechen Republic Muftiate',
      'dubai': 'Dubai',
      'egyptian': 'Egyptian',
      'france': 'French UOIF',
      'gulfRegion': 'Gulf',
      'indonesian': 'Indonesian',
      'iraqSunniEndowment': 'Sunni Endowment Office, Iraq',
      'jakim': 'JAKIM, Malaysia',
      'jordan': 'Jordanian',
      'karachi': 'Karachi',
      'kurdistan': 'Kurdistan Region Ministry of Endowments',
      'kuwait': 'Kuwaiti',
      'moonsightingCommittee': 'Moonsighting Committee',
      'morocco': 'Moroccan',
      'muslimWorldLeague': 'Muslim World League',
      'northAmerica': 'ISNA',
      'portugal': 'Portuguese',
      'qatar': 'Qatari',
      'russia': 'Russian',
      'russiaDumRf': 'Russian Federation Muftiate (DUM RF)',
      'singapore': 'Singapore',
      'tatarstan': 'Tatarstan Muftiate',
      'tunisia': 'Tunisian',
      'turkishCalendar': 'Traditional Turkish calendar',
      'turkiye': 'Turkish Diyanet',
      'ummAlQura': 'Umm al-Qura',
      'custom': 'Custom',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String adjustedFrom(String changes, String source) {
    return 'Adjusted: $changes from $source';
  }

  @override
  String minuteChange(String prayer, String change) {
    return '$prayer $change min';
  }

  @override
  String get listSeparator => ', ';

  @override
  String get adjustedMark => 'Adjusted';

  @override
  String get timesOutOfOrder =>
      'Your minute changes put the prayer times out of order. Please change them.';

  @override
  String get calculated => 'Calculated on this phone';

  @override
  String hijriDate(int day, String month, int year) {
    return '$day $month $year AH';
  }

  @override
  String hijriMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muharram',
      'm2': 'Safar',
      'm3': 'Rabi al-Awwal',
      'm4': 'Rabi al-Thani',
      'm5': 'Jumada al-Ula',
      'm6': 'Jumada al-Akhirah',
      'm7': 'Rajab',
      'm8': 'Sha\'ban',
      'm9': 'Ramadan',
      'm10': 'Shawwal',
      'm11': 'Dhu al-Qa\'dah',
      'm12': 'Dhu al-Hijjah',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get ummAlQuraCalendar => 'Umm al-Qura calendar';

  @override
  String get loadFailed =>
      'Couldn\'t load prayer times. Check your internet connection and try again.';

  @override
  String get retry => 'Try again';

  @override
  String get prayerAlerts => 'Prayer alerts';

  @override
  String get prayerAlertsHint =>
      'A notification when each of the five prayers starts';

  @override
  String get exactAlarmExplain =>
      'To alert you exactly when each prayer starts, Android asks you to allow \"Alarms and reminders\" for this app. Without it, alerts may come late.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get notNow => 'Not now';

  @override
  String get alertsMayBeLate =>
      'Prayer alerts may come late. You can allow exact timing in the phone\'s settings.';

  @override
  String get notificationsBlocked =>
      'Notifications aren\'t allowed for this app, so prayer alerts are off. You can allow them in the phone\'s settings.';

  @override
  String get widgetOpenApp => 'Open the app to update the times';

  @override
  String get calculatedMark => 'Calculated';

  @override
  String hijriMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muh',
      'm2': 'Saf',
      'm3': 'Rabi I',
      'm4': 'Rabi II',
      'm5': 'Jum I',
      'm6': 'Jum II',
      'm7': 'Raj',
      'm8': 'Sha',
      'm9': 'Ram',
      'm10': 'Shaw',
      'm11': 'Dhul Q',
      'm12': 'Dhul H',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get am => 'AM';

  @override
  String get pm => 'PM';

  @override
  String get display => 'Display';

  @override
  String get theme => 'Theme';

  @override
  String get asPhone => 'As the phone';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get colour => 'Colour';

  @override
  String get colourTeal => 'Teal';

  @override
  String get colourBlue => 'Blue';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourPurple => 'Purple';

  @override
  String get colourAmber => 'Amber';

  @override
  String get colourWallpaper => 'Wallpaper colours';

  @override
  String get colourWallpaperHint =>
      'Android 12 and newer; other phones show teal';

  @override
  String get colourHint => 'Widgets change colour on Android 12 and newer';

  @override
  String get asPhoneClockHint =>
      'A change on the phone shows when the app next starts';

  @override
  String get timeFormat => 'Time format';

  @override
  String get timeFormat12 => '12-hour (5:53 PM)';

  @override
  String get timeFormat24 => '24-hour (17:53)';

  @override
  String get timesShown => 'Times shown';

  @override
  String get timesShownHint =>
      'Hidden times are still counted down to, and their alerts still come.';

  @override
  String get prayerCalculation => 'Prayer calculation';

  @override
  String get method => 'Method';

  @override
  String get methodAutomatic => 'Automatic';

  @override
  String get methodAutomaticHint =>
      'Official timetables in London and Saudi Arabia, Muslim World League elsewhere';

  @override
  String angleOf(String prayer, String angle) {
    return '$prayer $angle';
  }

  @override
  String minutesAfterSunset(String prayer, int minutes) {
    return '$prayer $minutes min after sunset';
  }

  @override
  String get limitedBySeason => 'limited by season';

  @override
  String get customAngles => 'Custom angles';

  @override
  String get customAnglesHint =>
      'How far the sun is below the horizon at each time';

  @override
  String get byAngle => 'Angle';

  @override
  String get byMinutesAfterSunset => 'Minutes after sunset';

  @override
  String get atSunset => 'At sunset';

  @override
  String get highLatitude => 'High-latitude rule';

  @override
  String get highLatitudeHint =>
      'For places far from the equator, where the sky doesn\'t get dark enough, such as UK summers';

  @override
  String get highLatitudeAutomaticHint =>
      'Seventh of the night beyond 48°, middle of the night nearer the equator';

  @override
  String get middleOfTheNight => 'Middle of the night';

  @override
  String get middleOfTheNightHint =>
      'Not for UK summers: Isha would fall after midnight';

  @override
  String get seventhOfTheNight => 'Seventh of the night';

  @override
  String get twilightAngle => 'Twilight angle';

  @override
  String get minuteChanges => 'Minute changes';

  @override
  String minuteChangesHint(int max) {
    return 'Move a time earlier or later, by up to $max minutes. Changed times are labelled Adjusted.';
  }

  @override
  String minutesValue(String minutes) {
    return '$minutes min';
  }

  @override
  String decrease(String name) {
    return 'Decrease $name';
  }

  @override
  String increase(String name) {
    return 'Increase $name';
  }

  @override
  String untilTime(String time) {
    return 'until $time';
  }

  @override
  String atMidnight(String time) {
    return '$time (Islamic midnight)';
  }

  @override
  String get workedOut => 'Worked out from these times';

  @override
  String get workedOutHint =>
      'Not published by the source. Scholars differ on Imsak and on how long the forbidden times last.';

  @override
  String get imsak => 'Imsak (precaution)';

  @override
  String get imsakHint => 'The fast starts at Fajr';

  @override
  String get suhoorEnd => 'Suhoor ends';

  @override
  String get forbiddenTimes => 'Forbidden for voluntary prayer';

  @override
  String get forbiddenNote =>
      'Also after praying Fajr until sunrise, and after praying Asr until sunset.';

  @override
  String get forbiddenAfterSunrise => 'After sunrise';

  @override
  String get forbiddenBeforeDhuhr => 'Before Dhuhr';

  @override
  String get forbiddenBeforeMaghrib => 'Before Maghrib';

  @override
  String timeSpan(String from, String to) {
    return '$from–$to';
  }

  @override
  String get islamicMidnight => 'Islamic midnight';

  @override
  String get lastThird => 'Last third of the night';

  @override
  String get extraTimesShown => 'Worked-out times shown';

  @override
  String reminderTitle(String prayer, int minutes) {
    return '$prayer in $minutes min';
  }

  @override
  String get alertStop => 'Stop';

  @override
  String get alertSnooze => 'Snooze';

  @override
  String get channelSound => 'Prayer alerts';

  @override
  String get channelSilent => 'Silent prayer alerts';

  @override
  String get channelReminder => 'Prayer reminders';

  @override
  String get alertSound => 'Sound';

  @override
  String get alertSilent => 'Silent';

  @override
  String get alertOff => 'Off';

  @override
  String get noReminder => 'No reminder';

  @override
  String minutesBefore(int minutes) {
    return '$minutes min before';
  }

  @override
  String get snoozeFor => 'Snooze for';

  @override
  String get dndAtPrayer => 'Do Not Disturb at prayer';

  @override
  String get dndHint =>
      'Silences the phone after each prayer starts. Your own Do Not Disturb is never undone.';

  @override
  String get dndFor => 'Do Not Disturb for';

  @override
  String get dndRefused =>
      'Do Not Disturb access wasn\'t allowed, so it stays off.';

  @override
  String get fullScreenAlert => 'Full-screen alert';

  @override
  String get fullScreenHint => 'Over the lock screen, where Android allows it';

  @override
  String get fullScreenRefused =>
      'Android didn\'t allow full-screen alerts. You\'ll still get the normal alert.';

  @override
  String get tabTimes => 'Times';

  @override
  String get tabAlerts => 'Alerts';

  @override
  String get nowLabel => 'Now';

  @override
  String get endedLabel => 'Ended';

  @override
  String get nextPrayerLabel => 'Next prayer';

  @override
  String jamaahAt(String time) {
    return 'Jama\'ah $time';
  }

  @override
  String get shareApp => 'Share the app';

  @override
  String get shareMessage =>
      'Prayer Times: official timetables in London and Saudi Arabia, and clearly labelled calculated times elsewhere. In English and Arabic. https://github.com/M15UK/prayer-times';

  @override
  String get privacyPolicy => 'Privacy and sources';

  @override
  String get privacyKeepsTitle => 'What the app keeps';

  @override
  String get privacyKeeps =>
      'Your settings and the timetables it downloads, on this phone only. Uninstalling the app removes them.';

  @override
  String get privacyLocationTitle => 'Your location';

  @override
  String get privacyLocation =>
      'If you choose \"Use my location\", the app asks the phone for a rough location, to find the nearest place or work out the times. Your location never leaves the phone.';

  @override
  String get privacySendsTitle => 'What it sends';

  @override
  String get privacySends =>
      'To download timetables, the app asks our site on GitHub Pages for the chosen place\'s file. Like any website, GitHub sees your internet address and which file was asked for.';

  @override
  String get privacyNeverTitle => 'What it never does';

  @override
  String get privacyNever =>
      'No accounts, no ads and no tracking. Prayer alerts are set on the phone itself.';

  @override
  String get anglesUnconfirmed => 'angles not confirmed by the organisation';

  @override
  String get noMinuteChanges => 'None';

  @override
  String get aboutTheseTimes => 'About these times';

  @override
  String get timesInfo =>
      'Each prayer\'s end comes from the source\'s own times: Fajr ends at sunrise, and the others when the next prayer starts. Isha ends at Islamic midnight, which is worked out from Maghrib and Fajr. The faint times at the end of a row are jama\'ah times. Hijri dates follow the Umm al-Qura calendar.';

  @override
  String get sourcesTitle => 'Where the times come from';

  @override
  String get sources =>
      'London: London Unified Prayer Timetable (East London Mosque), used with their permission. Saudi Arabia: Umm al-Qura Calendar, by King Abdulaziz City for Science and Technology (KACST), used with its permission. Anywhere else, the times are worked out on this phone and labelled Calculated.';

  @override
  String get midnightWorkedOut => 'Islamic midnight (worked out)';
}
