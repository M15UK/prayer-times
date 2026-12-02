// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مواقيت الصلاة';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get startHeader => 'الأذان';

  @override
  String get jamaahHeader => 'الإقامة';

  @override
  String get settings => 'الإعدادات';

  @override
  String get location => 'الموقع';

  @override
  String get yourLocation => 'موقعك';

  @override
  String get useMyLocation => 'استخدم موقعي';

  @override
  String get searchPlaces => 'ابحث عن مدينة أو مسجد';

  @override
  String get noPlacesFound => 'لا توجد أماكن مطابقة';

  @override
  String get choosePlace => 'اختر مكانًا';

  @override
  String get locationUnavailable =>
      'تعذّر تحديد موقعك. اسمح بالوصول إلى الموقع، أو اختر مكانًا.';

  @override
  String get calculationUnavailable =>
      'لا يمكن حساب مواقيت الصلاة لمكانك بهذه الإعدادات (مثل المناطق القريبة جدًا من القطبين، أو إذا وقع العشاء بعد منتصف الليل). يُرجى اختيار مكان، أو تغيير حساب أوقات الصلاة في الإعدادات.';

  @override
  String get loadingTimes => 'جارٍ تحميل مواقيت الصلاة';

  @override
  String get hanafiNotPublished => 'هذا الجدول ينشر وقت العصر عند الجمهور فقط.';

  @override
  String get sourceUmmAlQura => 'تقويم أم القرى';

  @override
  String get language => 'اللغة';

  @override
  String get languagePhone => 'لغة الجهاز';

  @override
  String get asrTime => 'وقت العصر';

  @override
  String get asrStandard => 'الجمهور (الشافعي والمالكي والحنبلي)';

  @override
  String get asrHanafiOption => 'الحنفي';

  @override
  String nextPrayerIn(String prayer, String countdown) {
    return '$prayer بعد $countdown';
  }

  @override
  String source(String name) {
    return 'المصدر: $name';
  }

  @override
  String calculatedWith(String method) {
    return 'محسوبة على هذا الجهاز (طريقة $method)';
  }

  @override
  String methodName(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'algerian': 'الجزائر',
      'chechnya': 'الإدارة الدينية لمسلمي الشيشان',
      'dubai': 'دبي',
      'egyptian': 'الهيئة المصرية العامة للمساحة',
      'france': 'اتحاد المنظمات الإسلامية في فرنسا',
      'gulfRegion': 'منطقة الخليج',
      'indonesian': 'إندونيسيا',
      'iraqSunniEndowment': 'ديوان الوقف السني في العراق',
      'jakim': 'إدارة التنمية الإسلامية الماليزية (جاكيم)',
      'jordan': 'الأردن',
      'karachi': 'جامعة العلوم الإسلامية بكراتشي',
      'kurdistan': 'وزارة الأوقاف في إقليم كوردستان',
      'kuwait': 'الكويت',
      'moonsightingCommittee': 'لجنة رؤية الهلال',
      'morocco': 'المغرب',
      'muslimWorldLeague': 'رابطة العالم الإسلامي',
      'northAmerica': 'الجمعية الإسلامية لأمريكا الشمالية',
      'portugal': 'البرتغال',
      'qatar': 'قطر',
      'russia': 'روسيا',
      'russiaDumRf': 'الإدارة الدينية لمسلمي روسيا الاتحادية',
      'singapore': 'سنغافورة',
      'tatarstan': 'الإدارة الدينية لمسلمي تتارستان',
      'tunisia': 'تونس',
      'turkishCalendar': 'التقويم التركي التقليدي',
      'turkiye': 'الشؤون الدينية التركية',
      'ummAlQura': 'أم القرى',
      'custom': 'مخصّصة',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String adjustedFrom(String changes, String source) {
    return 'معدّلة: $changes عن $source';
  }

  @override
  String minuteChange(String prayer, String change) {
    return '$prayer $change د';
  }

  @override
  String get listSeparator => '، ';

  @override
  String get adjustedMark => 'معدّلة';

  @override
  String get timesOutOfOrder =>
      'تعديل الدقائق جعل أوقات الصلاة غير مرتّبة. يُرجى تغييره.';

  @override
  String get calculated => 'محسوبة على هذا الجهاز';

  @override
  String hijriDate(int day, String month, int year) {
    return '$day $month $year هـ';
  }

  @override
  String hijriMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'محرم',
      'm2': 'صفر',
      'm3': 'ربيع الأول',
      'm4': 'ربيع الآخر',
      'm5': 'جمادى الأولى',
      'm6': 'جمادى الآخرة',
      'm7': 'رجب',
      'm8': 'شعبان',
      'm9': 'رمضان',
      'm10': 'شوال',
      'm11': 'ذو القعدة',
      'm12': 'ذو الحجة',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get ummAlQuraCalendar => 'تقويم أم القرى';

  @override
  String get loadFailed =>
      'تعذّر تحميل مواقيت الصلاة. تحقّق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get prayerAlerts => 'تنبيهات الصلاة';

  @override
  String get exactAlarmExplain =>
      'لتنبيهك عند دخول وقت كل صلاة تماماً، يطلب أندرويد أن تسمح لهذا التطبيق بـ«المنبّهات والتذكيرات». بدون ذلك قد تتأخر التنبيهات.';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get alertsMayBeLate =>
      'قد تتأخر تنبيهات الصلاة. يمكنك السماح بالتوقيت الدقيق من إعدادات الهاتف.';

  @override
  String get notificationsBlocked =>
      'الإشعارات غير مسموح بها لهذا التطبيق، لذلك تنبيهات الصلاة متوقفة. يمكنك السماح بها من إعدادات الهاتف.';

  @override
  String get widgetOpenApp => 'افتح التطبيق لتحديث المواقيت';

  @override
  String get calculatedMark => 'محسوبة';

  @override
  String hijriMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'محرم',
      'm2': 'صفر',
      'm3': 'ربيع الأول',
      'm4': 'ربيع الآخر',
      'm5': 'جمادى الأولى',
      'm6': 'جمادى الآخرة',
      'm7': 'رجب',
      'm8': 'شعبان',
      'm9': 'رمضان',
      'm10': 'شوال',
      'm11': 'ذو القعدة',
      'm12': 'ذو الحجة',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get am => 'ص';

  @override
  String get pm => 'م';

  @override
  String get display => 'العرض';

  @override
  String get theme => 'المظهر';

  @override
  String get asPhone => 'حسب الهاتف';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get colour => 'اللون';

  @override
  String get colourTeal => 'فيروزي';

  @override
  String get colourBlue => 'أزرق';

  @override
  String get colourGreen => 'أخضر';

  @override
  String get colourPurple => 'بنفسجي';

  @override
  String get colourAmber => 'كهرماني';

  @override
  String get colourWallpaper => 'ألوان الخلفية';

  @override
  String get timeFormat => 'صيغة الوقت';

  @override
  String get timeFormat12 => '12 ساعة (5:53 م)';

  @override
  String get timeFormat24 => '24 ساعة (17:53)';

  @override
  String get timesShown => 'المواقيت المعروضة';

  @override
  String get prayerCalculation => 'حساب أوقات الصلاة';

  @override
  String get method => 'الطريقة';

  @override
  String get methodAutomatic => 'تلقائي';

  @override
  String get methodAutomaticHint => 'المواقيت الرسمية حيث توجد';

  @override
  String angleOf(String prayer, String angle) {
    return '$prayer $angle';
  }

  @override
  String minutesAfterSunset(String prayer, int minutes) {
    return '$prayer بعد الغروب بـ$minutes د';
  }

  @override
  String get limitedBySeason => 'مع حدود موسمية';

  @override
  String get customAngles => 'زوايا مخصّصة';

  @override
  String get byAngle => 'زاوية';

  @override
  String get byMinutesAfterSunset => 'دقائق بعد الغروب';

  @override
  String get atSunset => 'عند الغروب';

  @override
  String get highLatitude => 'قاعدة خطوط العرض العليا';

  @override
  String get middleOfTheNight => 'منتصف الليل';

  @override
  String get seventhOfTheNight => 'سُبع الليل';

  @override
  String get twilightAngle => 'زاوية الشفق';

  @override
  String get minuteChanges => 'تعديل الدقائق';

  @override
  String minutesValue(String minutes) {
    return '$minutes د';
  }

  @override
  String decrease(String name) {
    return 'إنقاص $name';
  }

  @override
  String increase(String name) {
    return 'زيادة $name';
  }

  @override
  String untilTime(String time) {
    return 'حتى $time';
  }

  @override
  String atMidnight(String time) {
    return '$time (منتصف الليل)';
  }

  @override
  String get workedOut => 'محسوبة من هذه الأوقات';

  @override
  String get imsak => 'الإمساك (احتياطًا)';

  @override
  String get suhoorEnd => 'نهاية السحور';

  @override
  String get forbiddenTimes => 'أوقات النهي عن صلاة النافلة';

  @override
  String get forbiddenNote =>
      'وكذلك بعد صلاة الفجر حتى الشروق، وبعد صلاة العصر حتى الغروب.';

  @override
  String get forbiddenAfterSunrise => 'بعد الشروق';

  @override
  String get forbiddenBeforeDhuhr => 'قبل الظهر';

  @override
  String get forbiddenBeforeMaghrib => 'قبل المغرب';

  @override
  String timeSpan(String from, String to) {
    return '$from–$to';
  }

  @override
  String get islamicMidnight => 'منتصف الليل';

  @override
  String get lastThird => 'الثلث الأخير من الليل';

  @override
  String get extraTimesShown => 'الأوقات المحسوبة المعروضة';

  @override
  String reminderTitle(String prayer, int minutes) {
    return '$prayer بعد $minutes د';
  }

  @override
  String get alertStop => 'إيقاف';

  @override
  String get alertSnooze => 'غفوة';

  @override
  String get channelSound => 'تنبيهات الصلاة';

  @override
  String get channelSilent => 'تنبيهات الصلاة الصامتة';

  @override
  String get channelReminder => 'تذكيرات الصلاة';

  @override
  String get alertSound => 'صوت';

  @override
  String get alertSilent => 'صامت';

  @override
  String get alertOff => 'متوقف';

  @override
  String get noReminder => 'بلا تذكير';

  @override
  String minutesBefore(int minutes) {
    return 'قبل $minutes د';
  }

  @override
  String get snoozeFor => 'مدة الغفوة';

  @override
  String get dndAtPrayer => 'عدم الإزعاج عند الصلاة';

  @override
  String get dndFor => 'مدة عدم الإزعاج';

  @override
  String get dndRefused =>
      'لم يُسمح بالوصول إلى عدم الإزعاج، لذا يبقى متوقفًا.';

  @override
  String get fullScreenAlert => 'تنبيه بملء الشاشة';

  @override
  String get fullScreenRefused =>
      'لم يسمح أندرويد بتنبيهات ملء الشاشة. سيصلك التنبيه العادي.';

  @override
  String get tabTimes => 'الأوقات';

  @override
  String get tabAlerts => 'التنبيهات';

  @override
  String jamaahAt(String time) {
    return 'الجماعة $time';
  }

  @override
  String get shareApp => 'مشاركة التطبيق';

  @override
  String get shareMessage =>
      'مواقيت الصلاة: الجداول الرسمية في لندن والسعودية، وأوقات محسوبة مذكور أنها محسوبة في غيرهما. بالعربية والإنجليزية. https://github.com/M15UK/prayer-times';

  @override
  String get privacyPolicy => 'الخصوصية والمصادر';

  @override
  String get privacyKeepsTitle => 'ما يحفظه التطبيق';

  @override
  String get privacyKeeps =>
      'إعداداتك والجداول التي ينزّلها، على هذا الهاتف فقط. حذف التطبيق يحذفها.';

  @override
  String get privacyLocationTitle => 'موقعك';

  @override
  String get privacyLocation =>
      'إذا اخترت «استخدام موقعي» يطلب التطبيق من الهاتف موقعًا تقريبيًا، ليجد أقرب مكان أو يحسب الأوقات. ولا يغادر موقعك الهاتف أبدًا.';

  @override
  String get privacySendsTitle => 'ما يرسله';

  @override
  String get privacySends =>
      'لتنزيل الجداول يطلب التطبيق من موقعنا على GitHub Pages ملف المكان الذي اخترته. ومثل أي موقع، يرى GitHub عنوانك على الإنترنت والملف المطلوب.';

  @override
  String get privacyNeverTitle => 'ما لا يفعله أبدًا';

  @override
  String get privacyNever =>
      'لا حسابات ولا إعلانات ولا تتبّع. وتُضبط تنبيهات الصلاة على الهاتف نفسه.';

  @override
  String get anglesUnconfirmed => 'الزوايا غير مؤكدة من الجهة نفسها';

  @override
  String get noMinuteChanges => 'لا يوجد';

  @override
  String get sourcesTitle => 'مصدر الأوقات';

  @override
  String get sources =>
      'لندن: جدول لندن الموحد لمواقيت الصلاة (مسجد شرق لندن)، بإذن منهم. السعودية: تقويم أم القرى، من مدينة الملك عبدالعزيز للعلوم والتقنية، بإذنها. وفي غيرهما تُحسب الأوقات على هذا الهاتف ويُذكر أنها محسوبة.';

  @override
  String prayerIn(String prayer) {
    return '$prayer بعد';
  }
}
