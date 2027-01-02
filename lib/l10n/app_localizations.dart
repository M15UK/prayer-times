import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
  ];

  /// App name, shown in the top bar and the phone's app switcher.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times'**
  String get appTitle;

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerSunrise;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// Column heading: when the prayer time begins (adhan).
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startHeader;

  /// Column heading: when the congregation prays (iqamah).
  ///
  /// In en, this message translates to:
  /// **'Jama\'ah'**
  String get jamaahHeader;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @yourLocation.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get yourLocation;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @searchPlaces.
  ///
  /// In en, this message translates to:
  /// **'Search for a city or mosque'**
  String get searchPlaces;

  /// No description provided for @noPlacesFound.
  ///
  /// In en, this message translates to:
  /// **'No places match'**
  String get noPlacesFound;

  /// No description provided for @choosePlace.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get choosePlace;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find your location. Allow location access, or choose a place.'**
  String get locationUnavailable;

  /// No description provided for @calculationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times can\'t be calculated for where you are with these settings (for example, very near the poles, or with Isha after midnight). Please choose a place, or change Prayer calculation in Settings.'**
  String get calculationUnavailable;

  /// No description provided for @loadingTimes.
  ///
  /// In en, this message translates to:
  /// **'Loading prayer times'**
  String get loadingTimes;

  /// No description provided for @hanafiNotPublished.
  ///
  /// In en, this message translates to:
  /// **'This timetable only publishes the standard Asr time.'**
  String get hanafiNotPublished;

  /// The credit agreed with KACST for official Saudi times. Keep the capital C.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura Calendar'**
  String get sourceUmmAlQura;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languagePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone\'s language'**
  String get languagePhone;

  /// No description provided for @asrTime.
  ///
  /// In en, this message translates to:
  /// **'Asr time'**
  String get asrTime;

  /// No description provided for @asrStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard (Shafi\'i, Maliki, Hanbali)'**
  String get asrStandard;

  /// No description provided for @asrHanafiOption.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get asrHanafiOption;

  /// Countdown to the next prayer.
  ///
  /// In en, this message translates to:
  /// **'{prayer} in {countdown}'**
  String nextPrayerIn(String prayer, String countdown);

  /// Where the times on screen came from.
  ///
  /// In en, this message translates to:
  /// **'Source: {name}'**
  String source(String name);

  /// Shown instead of a source for times worked out on the phone: the calculation method, never an official source.
  ///
  /// In en, this message translates to:
  /// **'Method: {method}'**
  String methodSource(String method);

  /// Calculated times' origin inside adjustedFrom.
  ///
  /// In en, this message translates to:
  /// **'the {method} method'**
  String methodNamed(String method);

  /// A calculation method's name, as listed and inside methodSource; method is its id.
  ///
  /// In en, this message translates to:
  /// **'{method, select, algerian{Algerian} chechnya{Chechen Republic Muftiate} dubai{Dubai} egyptian{Egyptian} france{French UOIF} gulfRegion{Gulf} indonesian{Indonesian} iraqSunniEndowment{Sunni Endowment Office, Iraq} jakim{JAKIM, Malaysia} jordan{Jordanian} karachi{Karachi} kurdistan{Kurdistan Region Ministry of Endowments} kuwait{Kuwaiti} moonsightingCommittee{Moonsighting Committee} morocco{Moroccan} muslimWorldLeague{Muslim World League} northAmerica{ISNA} portugal{Portuguese} qatar{Qatari} russia{Russian} russiaDumRf{Russian Federation Muftiate (DUM RF)} singapore{Singapore} tatarstan{Tatarstan Muftiate} tunisia{Tunisian} turkishCalendar{Traditional Turkish calendar} turkiye{Turkish Diyanet} ummAlQura{Umm al-Qura} custom{Custom} other{}}'**
  String methodName(String method);

  /// Source label for times the user moved by some minutes. Must always say they are adjusted.
  ///
  /// In en, this message translates to:
  /// **'Adjusted: {changes} from {source}'**
  String adjustedFrom(String changes, String source);

  /// No description provided for @minuteChange.
  ///
  /// In en, this message translates to:
  /// **'{prayer} {change} min'**
  String minuteChange(String prayer, String change);

  /// No description provided for @listSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @adjustedMark.
  ///
  /// In en, this message translates to:
  /// **'Adjusted'**
  String get adjustedMark;

  /// No description provided for @timesOutOfOrder.
  ///
  /// In en, this message translates to:
  /// **'Your minute changes put the prayer times out of order. Please change them.'**
  String get timesOutOfOrder;

  /// No description provided for @hijriDate.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} AH'**
  String hijriDate(int day, String month, int year);

  /// Hijri month name; month is m1 to m12.
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{Muharram} m2{Safar} m3{Rabi al-Awwal} m4{Rabi al-Thani} m5{Jumada al-Ula} m6{Jumada al-Akhirah} m7{Rajab} m8{Sha\'ban} m9{Ramadan} m10{Shawwal} m11{Dhu al-Qa\'dah} m12{Dhu al-Hijjah} other{}}'**
  String hijriMonth(String month);

  /// Joins two short pieces on one line: today's date and its Hijri date, or an alert's time and place. Arabic uses a comma, as a dot beside Arabic numerals reads as a zero.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get pairSeparator;

  /// No description provided for @ummAlQuraCalendar.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura calendar'**
  String get ummAlQuraCalendar;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load prayer times. Check your internet connection and try again.'**
  String get loadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @prayerAlerts.
  ///
  /// In en, this message translates to:
  /// **'Prayer alerts'**
  String get prayerAlerts;

  /// No description provided for @exactAlarmExplain.
  ///
  /// In en, this message translates to:
  /// **'To alert you exactly when each prayer starts, Android asks you to allow \"Alarms and reminders\" for this app. Without it, alerts may come late.'**
  String get exactAlarmExplain;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @alertsMayBeLate.
  ///
  /// In en, this message translates to:
  /// **'Prayer alerts may come late. You can allow exact timing in the phone\'s settings.'**
  String get alertsMayBeLate;

  /// No description provided for @notificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications aren\'t allowed for this app, so prayer alerts are off. You can allow them in the phone\'s settings.'**
  String get notificationsBlocked;

  /// No description provided for @widgetOpenApp.
  ///
  /// In en, this message translates to:
  /// **'Open the app to update the times'**
  String get widgetOpenApp;

  /// Short Hijri month name for the widgets; month is m1 to m12.
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{Muh} m2{Saf} m3{Rabi I} m4{Rabi II} m5{Jum I} m6{Jum II} m7{Raj} m8{Sha} m9{Ram} m10{Shaw} m11{Dhul Q} m12{Dhul H} other{}}'**
  String hijriMonthShort(String month);

  /// No description provided for @am.
  ///
  /// In en, this message translates to:
  /// **'AM'**
  String get am;

  /// No description provided for @pm.
  ///
  /// In en, this message translates to:
  /// **'PM'**
  String get pm;

  /// No description provided for @display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @asPhone.
  ///
  /// In en, this message translates to:
  /// **'As the phone'**
  String get asPhone;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @colour.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get colour;

  /// No description provided for @colourValley.
  ///
  /// In en, this message translates to:
  /// **'Valley'**
  String get colourValley;

  /// No description provided for @colourRiyadh.
  ///
  /// In en, this message translates to:
  /// **'Riyadh'**
  String get colourRiyadh;

  /// No description provided for @colourAlGhat.
  ///
  /// In en, this message translates to:
  /// **'Al Ghat'**
  String get colourAlGhat;

  /// No description provided for @colourAlGhatRoad.
  ///
  /// In en, this message translates to:
  /// **'Al Ghat road'**
  String get colourAlGhatRoad;

  /// No description provided for @timeFormat.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get timeFormat;

  /// No description provided for @timeFormat12.
  ///
  /// In en, this message translates to:
  /// **'12-hour (5:53 PM)'**
  String get timeFormat12;

  /// No description provided for @timeFormat24.
  ///
  /// In en, this message translates to:
  /// **'24-hour (17:53)'**
  String get timeFormat24;

  /// No description provided for @timesShown.
  ///
  /// In en, this message translates to:
  /// **'Times shown'**
  String get timesShown;

  /// No description provided for @prayerCalculation.
  ///
  /// In en, this message translates to:
  /// **'Prayer calculation'**
  String get prayerCalculation;

  /// No description provided for @method.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get method;

  /// No description provided for @methodAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get methodAutomatic;

  /// No description provided for @methodAutomaticHint.
  ///
  /// In en, this message translates to:
  /// **'Official times where available'**
  String get methodAutomaticHint;

  /// No description provided for @angleOf.
  ///
  /// In en, this message translates to:
  /// **'{prayer} {angle}'**
  String angleOf(String prayer, String angle);

  /// No description provided for @minutesAfterSunset.
  ///
  /// In en, this message translates to:
  /// **'{prayer} {minutes} min after sunset'**
  String minutesAfterSunset(String prayer, int minutes);

  /// No description provided for @limitedBySeason.
  ///
  /// In en, this message translates to:
  /// **'limited by season'**
  String get limitedBySeason;

  /// No description provided for @customAngles.
  ///
  /// In en, this message translates to:
  /// **'Custom angles'**
  String get customAngles;

  /// No description provided for @byAngle.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get byAngle;

  /// No description provided for @byMinutesAfterSunset.
  ///
  /// In en, this message translates to:
  /// **'Minutes after sunset'**
  String get byMinutesAfterSunset;

  /// No description provided for @atSunset.
  ///
  /// In en, this message translates to:
  /// **'At sunset'**
  String get atSunset;

  /// No description provided for @highLatitude.
  ///
  /// In en, this message translates to:
  /// **'High-latitude rule'**
  String get highLatitude;

  /// No description provided for @middleOfTheNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of the night'**
  String get middleOfTheNight;

  /// No description provided for @seventhOfTheNight.
  ///
  /// In en, this message translates to:
  /// **'Seventh of the night'**
  String get seventhOfTheNight;

  /// No description provided for @twilightAngle.
  ///
  /// In en, this message translates to:
  /// **'Twilight angle'**
  String get twilightAngle;

  /// No description provided for @minuteChanges.
  ///
  /// In en, this message translates to:
  /// **'Minute changes'**
  String get minuteChanges;

  /// No description provided for @minutesValue.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesValue(String minutes);

  /// Screen-reader label for a minus button.
  ///
  /// In en, this message translates to:
  /// **'Decrease {name}'**
  String decrease(String name);

  /// Screen-reader label for a plus button.
  ///
  /// In en, this message translates to:
  /// **'Increase {name}'**
  String increase(String name);

  /// When a prayer's time ends, under its start time.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String untilTime(String time);

  /// Isha's end, which is worked out (not from the source), so it says what it is.
  ///
  /// In en, this message translates to:
  /// **'{time} (midnight)'**
  String atMidnight(String time);

  /// Heading over Imsak, the forbidden times and the night times. Must say they are worked out, not the source's.
  ///
  /// In en, this message translates to:
  /// **'Worked out from these times'**
  String get workedOut;

  /// A precaution only: the fast itself starts at Fajr.
  ///
  /// In en, this message translates to:
  /// **'Imsak (precaution)'**
  String get imsak;

  /// The last time to eat before a fast: Fajr.
  ///
  /// In en, this message translates to:
  /// **'Suhoor ends'**
  String get suhoorEnd;

  /// Heading over the times voluntary (nafl) prayer is forbidden.
  ///
  /// In en, this message translates to:
  /// **'Forbidden for voluntary prayer'**
  String get forbiddenTimes;

  /// No description provided for @forbiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Also after praying Fajr until sunrise, and after praying Asr until sunset.'**
  String get forbiddenNote;

  /// No description provided for @forbiddenAfterSunrise.
  ///
  /// In en, this message translates to:
  /// **'After sunrise'**
  String get forbiddenAfterSunrise;

  /// No description provided for @forbiddenBeforeDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Before Dhuhr'**
  String get forbiddenBeforeDhuhr;

  /// No description provided for @forbiddenBeforeMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Before Maghrib'**
  String get forbiddenBeforeMaghrib;

  /// No description provided for @timeSpan.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to}'**
  String timeSpan(String from, String to);

  /// No description provided for @islamicMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get islamicMidnight;

  /// No description provided for @lastThird.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night'**
  String get lastThird;

  /// No description provided for @extraTimesShown.
  ///
  /// In en, this message translates to:
  /// **'Worked-out times shown'**
  String get extraTimesShown;

  /// A reminder before a prayer.
  ///
  /// In en, this message translates to:
  /// **'{prayer} in {minutes} min'**
  String reminderTitle(String prayer, int minutes);

  /// Button on a prayer alert: dismisses it and stops its sound.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get alertStop;

  /// Button on a prayer alert: brings it back after the chosen minutes.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get alertSnooze;

  /// Name of the notification channel, shown in Android's settings.
  ///
  /// In en, this message translates to:
  /// **'Prayer alerts'**
  String get channelSound;

  /// No description provided for @channelSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent prayer alerts'**
  String get channelSilent;

  /// No description provided for @channelReminder.
  ///
  /// In en, this message translates to:
  /// **'Prayer reminders'**
  String get channelReminder;

  /// No description provided for @alertSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get alertSound;

  /// No description provided for @alertSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get alertSilent;

  /// No alert for this time (not the Stop button).
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get alertOff;

  /// No description provided for @noReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get noReminder;

  /// No description provided for @minutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String minutesBefore(int minutes);

  /// No description provided for @snoozeFor.
  ///
  /// In en, this message translates to:
  /// **'Snooze for'**
  String get snoozeFor;

  /// No description provided for @dndAtPrayer.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb at prayer'**
  String get dndAtPrayer;

  /// No description provided for @dndFor.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb for'**
  String get dndFor;

  /// No description provided for @dndRefused.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb access wasn\'t allowed, so it stays off.'**
  String get dndRefused;

  /// No description provided for @fullScreenAlert.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alert'**
  String get fullScreenAlert;

  /// No description provided for @fullScreenRefused.
  ///
  /// In en, this message translates to:
  /// **'Android didn\'t allow full-screen alerts. You\'ll still get the normal alert.'**
  String get fullScreenRefused;

  /// Top tab: today's times.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get tabTimes;

  /// Top tab: the prayer alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get tabAlerts;

  /// Top tab: the Hijri calendar and the monthly timetable.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// Button beside the month's name: every day's times in a table. Only screen readers and a long press show it.
  ///
  /// In en, this message translates to:
  /// **'Monthly timetable'**
  String get monthlyTimetable;

  /// The same button while the timetable is open: back to the calendar.
  ///
  /// In en, this message translates to:
  /// **'Month view'**
  String get monthView;

  /// The Gregorian months a Hijri month falls in.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String monthsSpanned(String first, String last);

  /// A day marked in gold on the calendar.
  ///
  /// In en, this message translates to:
  /// **'{occasion, select, ramadan{First day of Ramadan} eidAlFitr{Eid al-Fitr} eidAlAdha{Eid al-Adha} other{}}'**
  String occasion(String occasion);

  /// No description provided for @noTimesThatDay.
  ///
  /// In en, this message translates to:
  /// **'No times for this day'**
  String get noTimesThatDay;

  /// No description provided for @noTimesThatMonth.
  ///
  /// In en, this message translates to:
  /// **'No times for this month'**
  String get noTimesThatMonth;

  /// Top tab: the Qibla compass. Also shown large on it when the user faces the Qibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get tabQibla;

  /// Read out by screen readers before how far to turn, such as 34°. Not shown.
  ///
  /// In en, this message translates to:
  /// **'To your right'**
  String get qiblaTurnRight;

  /// No description provided for @qiblaTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'To your left'**
  String get qiblaTurnLeft;

  /// Small, over the large word Qibla, when the user faces it.
  ///
  /// In en, this message translates to:
  /// **'You\'re facing the'**
  String get qiblaAhead;

  /// Over the Qibla's direction, such as 119°, on a phone with no compass.
  ///
  /// In en, this message translates to:
  /// **'From north'**
  String get qiblaFromNorth;

  /// No description provided for @qiblaDetails.
  ///
  /// In en, this message translates to:
  /// **'{degrees}° from north, {distance} km to Makkah'**
  String qiblaDetails(String degrees, String distance);

  /// Shown when the compass needs calibrating.
  ///
  /// In en, this message translates to:
  /// **'Draw an 8 with your device'**
  String get compassWeak;

  /// Shown when something magnetic near the phone turns its compass.
  ///
  /// In en, this message translates to:
  /// **'The compass may be wrong here'**
  String get compassDisturbed;

  /// No description provided for @compassDisturbedAdvice.
  ///
  /// In en, this message translates to:
  /// **'Metal nearby is pulling it'**
  String get compassDisturbedAdvice;

  /// No description provided for @compassMissing.
  ///
  /// In en, this message translates to:
  /// **'This device has no compass'**
  String get compassMissing;

  /// One letter on the compass ring.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get compassNorth;

  /// No description provided for @compassEast.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get compassEast;

  /// No description provided for @compassSouth.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get compassSouth;

  /// No description provided for @compassWest.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get compassWest;

  /// Under a prayer's times: its congregation time.
  ///
  /// In en, this message translates to:
  /// **'Jama\'ah {time}'**
  String jamaahAt(String time);

  /// No description provided for @shareApp.
  ///
  /// In en, this message translates to:
  /// **'Share the app'**
  String get shareApp;

  /// Sent through the phone's share sheet. Keep the link as it is.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times: official timetables in London and Saudi Arabia, and clearly labelled calculated times elsewhere. In English and Arabic. https://github.com/M15UK/prayer-times'**
  String get shareMessage;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy and sources'**
  String get privacyPolicy;

  /// Ends a method's hint in the method list when the organisation has not published its angles (see docs/sources.md).
  ///
  /// In en, this message translates to:
  /// **'angles not confirmed by the organisation'**
  String get anglesUnconfirmed;

  /// No description provided for @noMinuteChanges.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noMinuteChanges;

  /// No description provided for @sourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the times come from'**
  String get sourcesTitle;

  /// Full credits as agreed with London Unified and KACST. Keep the names exact.
  ///
  /// In en, this message translates to:
  /// **'London: London Unified Prayer Timetable (East London Mosque), used with their permission. Saudi Arabia: Umm al-Qura Calendar, by King Abdulaziz City for Science and Technology (KACST), used with its permission. Anywhere else, the times are worked out on this phone and labelled Calculated.'**
  String get sources;

  /// Over the countdown in the top card, so it reads as a sentence: Asr in 2:08:00.
  ///
  /// In en, this message translates to:
  /// **'{prayer} in'**
  String prayerIn(String prayer);

  /// Top of the privacy policy. Update the date whenever the policy changes, here and in docs/privacy.md.
  ///
  /// In en, this message translates to:
  /// **'Last updated 31 December 2026'**
  String get privacyUpdated;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times is a free, open source app. This policy explains what information the app uses and why. In short, we don\'t collect any personal information.'**
  String get privacyIntro;

  /// No description provided for @privacyCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'Information we collect'**
  String get privacyCollectTitle;

  /// No description provided for @privacyCollect.
  ///
  /// In en, this message translates to:
  /// **'None. The app has no account, no ads, no analytics and no tracking, and it never sends us anything about you.'**
  String get privacyCollect;

  /// No description provided for @privacyLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get privacyLocationTitle;

  /// No description provided for @privacyLocation.
  ///
  /// In en, this message translates to:
  /// **'If you choose \"Use my location\", the app asks your phone for your approximate location. It\'s used only on your phone, to find the nearest city or work out the prayer times and the Qibla, and it never leaves your phone. You can turn location off at any time in your phone\'s settings and choose a city instead.'**
  String get privacyLocation;

  /// No description provided for @privacyDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Information kept on your phone'**
  String get privacyDeviceTitle;

  /// No description provided for @privacyDevice.
  ///
  /// In en, this message translates to:
  /// **'Your settings, your chosen place and the timetables the app downloads are saved on your phone, so the app works offline. Prayer alerts are set on your phone too.'**
  String get privacyDevice;

  /// No description provided for @privacyInternetTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet use'**
  String get privacyInternetTitle;

  /// No description provided for @privacyInternet.
  ///
  /// In en, this message translates to:
  /// **'To keep timetables up to date, the app downloads files from our website, hosted on GitHub Pages (m15uk.github.io). Like any website, GitHub receives your IP address and the name of the file requested, which shows the city chosen. About once a day it also asks GitHub (api.github.com) whether a newer version of the app is out; GitHub receives your IP address then too. GitHub\'s privacy statement covers this: docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement'**
  String get privacyInternet;

  /// No description provided for @privacyPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get privacyPermissionsTitle;

  /// No description provided for @privacyPermissions.
  ///
  /// In en, this message translates to:
  /// **'Approximate location, only for \"Use my location\". Notifications and alarms, for prayer alerts on time, set again after the phone restarts. Do Not Disturb access and full screen alerts, only if you turn them on. Internet, for timetable downloads and to look for a newer version. You can refuse or withdraw any of these in your phone\'s settings.'**
  String get privacyPermissions;

  /// No description provided for @privacySharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get privacySharingTitle;

  /// No description provided for @privacySharing.
  ///
  /// In en, this message translates to:
  /// **'We don\'t sell, rent or share any information. The app contains no advertising or analytics code.'**
  String get privacySharing;

  /// No description provided for @privacyChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyChildrenTitle;

  /// No description provided for @privacyChildren.
  ///
  /// In en, this message translates to:
  /// **'The app is suitable for all ages and collects no information from anyone, including children.'**
  String get privacyChildren;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your information'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyDelete.
  ///
  /// In en, this message translates to:
  /// **'Clear the app\'s storage or uninstall the app, and everything it saved on your phone is deleted.'**
  String get privacyDelete;

  /// No description provided for @privacyChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes to this policy'**
  String get privacyChangesTitle;

  /// No description provided for @privacyChanges.
  ///
  /// In en, this message translates to:
  /// **'If this policy changes, the new version will appear here with a new date.'**
  String get privacyChanges;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContactTitle;

  /// No description provided for @privacyContact.
  ///
  /// In en, this message translates to:
  /// **'For questions about this policy, open an issue at github.com/M15UK/prayer-times/issues'**
  String get privacyContact;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// Button: downloads the newer version of the app
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// Button: closes the update pop-up until tomorrow
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// Settings row and page: choose, colour and add the home-screen widgets.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get widgets;

  /// A widget's name, by HomeWidget. The phone's own widget list has the same names (android/app/src/main/res/values/strings.xml).
  ///
  /// In en, this message translates to:
  /// **'{widget, select, glassSmall{Timer, small} glassWide{Timer, wide} glass{Timer} glassDay{Timer and prayers} lockSmall{Timer, small} lockWide{Timer, wide} day{Today\'s prayers} strip{Prayer row} slim{Next prayer strip} next{Next prayer} hijriDay{Hijri date} sun{Sun and prayers} hijriMonth{Hijri month} ring{Ring} ramadan{Ramadan countdown} list{Prayer list} mini{Next prayer (mini)} dateLocation{Date and location} prayerStrip{Prayer strip} fullHorizontal{Full horizontal} digitalClock{Digital clock} fullVertical{Full vertical} other{}}'**
  String widgetName(String widget);

  /// Heading on the Widgets page: the widgets already added, each with its own settings.
  ///
  /// In en, this message translates to:
  /// **'On your home screen'**
  String get widgetsPlaced;

  /// No description provided for @widgetsLocked.
  ///
  /// In en, this message translates to:
  /// **'On your lock screen'**
  String get widgetsLocked;

  /// Heading on the Widgets page: every widget there is.
  ///
  /// In en, this message translates to:
  /// **'Add a widget'**
  String get widgetsToAdd;

  /// Heading in a widget's settings: the parts that can be switched on and off.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get widgetShows;

  /// No description provided for @widgetPartTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get widgetPartTimer;

  /// No description provided for @widgetPartLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get widgetPartLine;

  /// No description provided for @widgetPartTime.
  ///
  /// In en, this message translates to:
  /// **'Time of the adhan'**
  String get widgetPartTime;

  /// No description provided for @widgetPartTimes.
  ///
  /// In en, this message translates to:
  /// **'All six times'**
  String get widgetPartTimes;

  /// No description provided for @widgetPartDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get widgetPartDate;

  /// No description provided for @widgetPartPlace.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get widgetPartPlace;

  /// No description provided for @widgetTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get widgetTextSize;

  /// No description provided for @textSmaller.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSmaller;

  /// No description provided for @textLarger.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textLarger;

  /// Heading in a widget's settings: what it stands on.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get widgetLook;

  /// Widget look: see-through glass over the wallpaper, with its own level.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get lookLiquid;

  /// Slider: how white the glass is, from Clear to White.
  ///
  /// In en, this message translates to:
  /// **'Glass level'**
  String get lookLevel;

  /// Widget look: the painting changes with the next prayer.
  ///
  /// In en, this message translates to:
  /// **'Paintings'**
  String get lookPrayers;

  /// No description provided for @lookGlass.
  ///
  /// In en, this message translates to:
  /// **'Dark glass'**
  String get lookGlass;

  /// No description provided for @lookWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get lookWhite;

  /// Widget look: no card, the words straight on the wallpaper.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get lookClear;

  /// Widget look: a card in a colour the user picks.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour'**
  String get lookOwn;

  /// Slider: the hue of the user's own colour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get lookColour;

  /// Slider: how dark or light the user's own colour is.
  ///
  /// In en, this message translates to:
  /// **'Shade'**
  String get lookShade;

  /// No description provided for @addToHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addToHomeScreen;

  /// Shown when the phone's home screen app doesn't let apps add widgets.
  ///
  /// In en, this message translates to:
  /// **'Add it from your home screen\'s own Widgets list'**
  String get addWidgetByHand;

  /// Widget, under the word Ramadan.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{tomorrow} other{in {days} days}}'**
  String ramadanIn(int days);

  /// Widget during Ramadan, under the word Ramadan.
  ///
  /// In en, this message translates to:
  /// **'day {day}'**
  String ramadanDay(int day);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
