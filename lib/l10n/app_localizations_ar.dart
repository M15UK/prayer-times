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
  String methodSource(String method) {
    return 'الطريقة: $method';
  }

  @override
  String methodNamed(String method) {
    return 'طريقة $method';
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
  String get pairSeparator => '، ';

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
  String get colour => 'النمط';

  @override
  String get colourSky => 'السماء';

  @override
  String get colourValley => 'الوادي';

  @override
  String get colourRiyadh => 'الرياض';

  @override
  String get colourAlGhat => 'الغاط';

  @override
  String get colourAlGhatRoad => 'طلعة الغاط';

  @override
  String get colourWarm => 'دافئ';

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

  @override
  String get privacyUpdated => 'آخر تحديث: 2 ديسمبر 2026';

  @override
  String get privacyIntro =>
      'مواقيت الصلاة تطبيق مجاني مفتوح المصدر. توضح هذه السياسة المعلومات التي يستخدمها التطبيق وسبب ذلك. وباختصار: لا نجمع أي معلومات شخصية.';

  @override
  String get privacyCollectTitle => 'المعلومات التي نجمعها';

  @override
  String get privacyCollect =>
      'لا شيء. لا يوجد في التطبيق حساب ولا إعلانات ولا أدوات تحليل ولا تتبّع، ولا يرسل إلينا أي شيء عنك.';

  @override
  String get privacyLocationTitle => 'موقعك';

  @override
  String get privacyLocation =>
      'إذا اخترت «استخدام موقعي» يطلب التطبيق من هاتفك موقعك التقريبي. ويُستخدم على هاتفك فقط، لإيجاد أقرب مدينة أو لحساب أوقات الصلاة، ولا يغادر هاتفك أبدًا. ويمكنك إيقاف الموقع في أي وقت من إعدادات هاتفك واختيار مدينة بدلًا منه.';

  @override
  String get privacyDeviceTitle => 'ما يُحفظ على هاتفك';

  @override
  String get privacyDevice =>
      'تُحفظ إعداداتك والمكان الذي اخترته والجداول التي ينزّلها التطبيق على هاتفك، ليعمل التطبيق دون اتصال. وتُضبط تنبيهات الصلاة على هاتفك أيضًا.';

  @override
  String get privacyInternetTitle => 'استخدام الإنترنت';

  @override
  String get privacyInternet =>
      'لتبقى الجداول محدّثة ينزّل التطبيق ملفات من موقعنا المستضاف على GitHub Pages ‏(m15uk.github.io). ومثل أي موقع، يستلم GitHub عنوان IP الخاص بك واسم الملف المطلوب، وهو يدل على المدينة المختارة. وتنطبق على ذلك سياسة الخصوصية لدى GitHub: docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement';

  @override
  String get privacyPermissionsTitle => 'الأذونات';

  @override
  String get privacyPermissions =>
      'الموقع التقريبي، لخيار «استخدام موقعي» فقط. الإشعارات والمنبّهات، لتنبيهات الصلاة في وقتها، وتُضبط من جديد بعد إعادة تشغيل الهاتف. الوصول إلى «عدم الإزعاج» والتنبيه بملء الشاشة، فقط إذا شغّلتهما. والإنترنت، لتنزيل الجداول. ويمكنك رفض أي منها أو سحبه من إعدادات هاتفك.';

  @override
  String get privacySharingTitle => 'المشاركة';

  @override
  String get privacySharing =>
      'لا نبيع أي معلومات ولا نؤجّرها ولا نشاركها. ولا يحتوي التطبيق على أي شيفرة للإعلانات أو التحليل.';

  @override
  String get privacyChildrenTitle => 'الأطفال';

  @override
  String get privacyChildren =>
      'التطبيق مناسب لجميع الأعمار، ولا يجمع أي معلومات من أي أحد، بمن فيهم الأطفال.';

  @override
  String get privacyDeleteTitle => 'حذف معلوماتك';

  @override
  String get privacyDelete =>
      'امسح بيانات التطبيق أو احذفه، فيُحذف كل ما حفظه على هاتفك.';

  @override
  String get privacyChangesTitle => 'التغييرات على هذه السياسة';

  @override
  String get privacyChanges =>
      'إذا تغيّرت هذه السياسة فستظهر النسخة الجديدة هنا بتاريخ جديد.';

  @override
  String get privacyContactTitle => 'التواصل';

  @override
  String get privacyContact =>
      'لأي سؤال عن هذه السياسة افتح بلاغًا على github.com/M15UK/prayer-times/issues';
}
