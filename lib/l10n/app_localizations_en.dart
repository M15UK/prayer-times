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
  String get asrHanafiOption => 'Hanafi';

  @override
  String nextPrayerIn(String prayer, String countdown) {
    return '$prayer in $countdown';
  }

  @override
  String source(String name) {
    return 'Source: $name';
  }

  @override
  String methodSource(String method) {
    return 'Method: $method';
  }

  @override
  String methodNamed(String method) {
    return 'the $method method';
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
  String get pairSeparator => ' · ';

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
  String get colour => 'Style';

  @override
  String get colourValley => 'Valley';

  @override
  String get colourRiyadh => 'Riyadh';

  @override
  String get colourAlGhat => 'Al Ghat';

  @override
  String get colourAlGhatRoad => 'Al Ghat road';

  @override
  String get timeFormat => 'Time format';

  @override
  String get timeFormat12 => '12-hour (5:53 PM)';

  @override
  String get timeFormat24 => '24-hour (17:53)';

  @override
  String get timesShown => 'Times shown';

  @override
  String get prayerCalculation => 'Prayer calculation';

  @override
  String get method => 'Method';

  @override
  String get methodAutomatic => 'Automatic';

  @override
  String get methodAutomaticHint => 'Official times where available';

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
  String get byAngle => 'Angle';

  @override
  String get byMinutesAfterSunset => 'Minutes after sunset';

  @override
  String get atSunset => 'At sunset';

  @override
  String get highLatitude => 'High-latitude rule';

  @override
  String get middleOfTheNight => 'Middle of the night';

  @override
  String get seventhOfTheNight => 'Seventh of the night';

  @override
  String get twilightAngle => 'Twilight angle';

  @override
  String get minuteChanges => 'Minute changes';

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
    return '$time (midnight)';
  }

  @override
  String get workedOut => 'Worked out from these times';

  @override
  String get imsak => 'Imsak (precaution)';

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
  String get islamicMidnight => 'Midnight';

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
  String get dndFor => 'Do Not Disturb for';

  @override
  String get dndRefused =>
      'Do Not Disturb access wasn\'t allowed, so it stays off.';

  @override
  String get fullScreenAlert => 'Full-screen alert';

  @override
  String get fullScreenRefused =>
      'Android didn\'t allow full-screen alerts. You\'ll still get the normal alert.';

  @override
  String get tabTimes => 'Times';

  @override
  String get tabAlerts => 'Alerts';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get monthlyTimetable => 'Monthly timetable';

  @override
  String get monthView => 'Month view';

  @override
  String monthsSpanned(String first, String last) {
    return '$first to $last';
  }

  @override
  String occasion(String occasion) {
    String _temp0 = intl.Intl.selectLogic(occasion, {
      'ramadan': 'First day of Ramadan',
      'eidAlFitr': 'Eid al-Fitr',
      'eidAlAdha': 'Eid al-Adha',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get noTimesThatDay => 'No times for this day';

  @override
  String get noTimesThatMonth => 'No times for this month';

  @override
  String get tabQibla => 'Qibla';

  @override
  String get qiblaTurnRight => 'To your right';

  @override
  String get qiblaTurnLeft => 'To your left';

  @override
  String get qiblaAhead => 'You\'re facing the';

  @override
  String get qiblaFromNorth => 'From north';

  @override
  String qiblaDetails(String degrees, String distance) {
    return '$degrees° from north, $distance km to Makkah';
  }

  @override
  String get compassWeak => 'Draw an 8 with your device';

  @override
  String get compassDisturbed => 'The compass may be wrong here';

  @override
  String get compassDisturbedAdvice => 'Metal nearby is pulling it';

  @override
  String get compassMissing => 'This device has no compass';

  @override
  String get compassNorth => 'N';

  @override
  String get compassEast => 'E';

  @override
  String get compassSouth => 'S';

  @override
  String get compassWest => 'W';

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
  String get anglesUnconfirmed => 'angles not confirmed by the organisation';

  @override
  String get noMinuteChanges => 'None';

  @override
  String get sourcesTitle => 'Where the times come from';

  @override
  String get sources =>
      'London: London Unified Prayer Timetable (East London Mosque), used with their permission. Saudi Arabia: Umm al-Qura Calendar, by King Abdulaziz City for Science and Technology (KACST), used with its permission. Anywhere else, the times are worked out on this phone and labelled Calculated.';

  @override
  String prayerIn(String prayer) {
    return '$prayer in';
  }

  @override
  String get privacyUpdated => 'Last updated 31 December 2026';

  @override
  String get privacyIntro =>
      'Prayer Times is a free, open source app. This policy explains what information the app uses and why. In short, we don\'t collect any personal information.';

  @override
  String get privacyCollectTitle => 'Information we collect';

  @override
  String get privacyCollect =>
      'None. The app has no account, no ads, no analytics and no tracking, and it never sends us anything about you.';

  @override
  String get privacyLocationTitle => 'Your location';

  @override
  String get privacyLocation =>
      'If you choose \"Use my location\", the app asks your phone for your approximate location. It\'s used only on your phone, to find the nearest city or work out the prayer times and the Qibla, and it never leaves your phone. You can turn location off at any time in your phone\'s settings and choose a city instead.';

  @override
  String get privacyDeviceTitle => 'Information kept on your phone';

  @override
  String get privacyDevice =>
      'Your settings, your chosen place and the timetables the app downloads are saved on your phone, so the app works offline. Prayer alerts are set on your phone too.';

  @override
  String get privacyInternetTitle => 'Internet use';

  @override
  String get privacyInternet =>
      'To keep timetables up to date, the app downloads files from our website, hosted on GitHub Pages (m15uk.github.io). Like any website, GitHub receives your IP address and the name of the file requested, which shows the city chosen. About once a day it also asks GitHub (api.github.com) whether a newer version of the app is out; GitHub receives your IP address then too. GitHub\'s privacy statement covers this: docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement';

  @override
  String get privacyPermissionsTitle => 'Permissions';

  @override
  String get privacyPermissions =>
      'Approximate location, only for \"Use my location\". Notifications and alarms, for prayer alerts on time, set again after the phone restarts. Do Not Disturb access and full screen alerts, only if you turn them on. Internet, for timetable downloads and to look for a newer version. You can refuse or withdraw any of these in your phone\'s settings.';

  @override
  String get privacySharingTitle => 'Sharing';

  @override
  String get privacySharing =>
      'We don\'t sell, rent or share any information. The app contains no advertising or analytics code.';

  @override
  String get privacyChildrenTitle => 'Children';

  @override
  String get privacyChildren =>
      'The app is suitable for all ages and collects no information from anyone, including children.';

  @override
  String get privacyDeleteTitle => 'Deleting your information';

  @override
  String get privacyDelete =>
      'Clear the app\'s storage or uninstall the app, and everything it saved on your phone is deleted.';

  @override
  String get privacyChangesTitle => 'Changes to this policy';

  @override
  String get privacyChanges =>
      'If this policy changes, the new version will appear here with a new date.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get privacyContact =>
      'For questions about this policy, open an issue at github.com/M15UK/prayer-times/issues';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get widgets => 'Widgets';

  @override
  String widgetName(String widget) {
    String _temp0 = intl.Intl.selectLogic(widget, {
      'glassSmall': 'Timer, small',
      'glassWide': 'Timer, wide',
      'glass': 'Timer',
      'glassDay': 'Timer and prayers',
      'lockSmall': 'Timer, small',
      'lockWide': 'Timer, wide',
      'day': 'Today\'s prayers',
      'strip': 'Prayer row',
      'slim': 'Next prayer strip',
      'next': 'Next prayer',
      'hijriDay': 'Hijri date',
      'sun': 'Sun and prayers',
      'hijriMonth': 'Hijri month',
      'ring': 'Ring',
      'ramadan': 'Ramadan countdown',
      'list': 'Prayer list',
      'mini': 'Next prayer (mini)',
      'dateLocation': 'Date and location',
      'prayerStrip': 'Prayer strip',
      'fullHorizontal': 'Full horizontal',
      'digitalClock': 'Digital clock',
      'fullVertical': 'Full vertical',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get widgetsPlaced => 'On your home screen';

  @override
  String get widgetsLocked => 'On your lock screen';

  @override
  String get widgetsToAdd => 'Add a widget';

  @override
  String get widgetShows => 'Show';

  @override
  String get widgetPartTimer => 'Timer';

  @override
  String get widgetPartLine => 'Line';

  @override
  String get widgetPartTime => 'Time of the adhan';

  @override
  String get widgetPartTimes => 'All six times';

  @override
  String get widgetPartDate => 'Date';

  @override
  String get widgetPartPlace => 'City';

  @override
  String get widgetTextSize => 'Text size';

  @override
  String get textSmaller => 'Small';

  @override
  String get textLarger => 'Large';

  @override
  String get widgetLook => 'Look';

  @override
  String get lookLiquid => 'Glass';

  @override
  String get lookLevel => 'Glass level';

  @override
  String get lookPrayers => 'Paintings';

  @override
  String get lookGlass => 'Dark glass';

  @override
  String get lookWhite => 'White';

  @override
  String get lookClear => 'Clear';

  @override
  String get lookOwn => 'Pick a colour';

  @override
  String get lookColour => 'Colour';

  @override
  String get lookShade => 'Shade';

  @override
  String get addToHomeScreen => 'Add';

  @override
  String get addWidgetByHand =>
      'Add it from your home screen\'s own Widgets list';

  @override
  String ramadanIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
    );
    return '$_temp0';
  }

  @override
  String ramadanDay(int day) {
    return 'day $day';
  }
}
