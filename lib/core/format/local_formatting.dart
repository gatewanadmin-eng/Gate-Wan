/// Localized digits, dates and small helpers.
class LocalFormatting {
  static const _easternArabic = '۰۱۲۳۴۵۶۷۸۹';
  static const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  static const _devanagari = '०१२३४५६७८९';
  static const _bengali = '০১২৩৪৫৬৭৮৯';
  static const _gujarati = '૦૧૨૩૪૫૬૭૮૯';
  static const _gurmukhi = '੦੧੨੩੪੫੬੭੮੯';
  static const _tamil = '௦௧௨௩௪௫௬௭௮௯';
  static const _thai = '๐๑๒๓๔๕๖๗๘๙';
  static const _myanmar = '၀၁၂၃၄၅၆၇၈၉';

  static String? numberAlphabet(String language) {
    switch (language) {
      case 'fa':
      case 'ps':
      case 'ur':
        return _easternArabic;
      case 'ar':
      case 'ckb':
      case 'sd':
        return _arabicIndic;
      case 'hi':
      case 'mr':
      case 'ne':
        return _devanagari;
      case 'bn':
        return _bengali;
      case 'gu':
        return _gujarati;
      case 'pa':
        return _gurmukhi;
      case 'ta':
        return _tamil;
      case 'th':
        return _thai;
      case 'my':
        return _myanmar;
      default:
        return null;
    }
  }

  /// Converts ASCII digits in [input] to the digits of [language].
  static String digits(String input, String language) {
    final alphabet = numberAlphabet(language);
    if (alphabet == null) return input;
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.write(alphabet[rune - 0x30]);
      } else {
        buffer.write(String.fromCharCode(rune));
      }
    }
    return buffer.toString();
  }

  static const _monthNamesFa = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  /// Converts a Gregorian date into the Solar Hijri date (jalaali algorithm).
  static (int, int, int) toJalali(DateTime date) {
    final gy = date.year;
    final gm = date.month;
    final gd = date.day;
    const gDaysInMonth = [
      0,
      31,
      59,
      90,
      120,
      151,
      181,
      212,
      243,
      273,
      304,
      334,
    ];
    var jy = gy <= 1600 ? 0 : 979;
    final gy2 = gy <= 1600 ? gy - 621 : gy - 1600;
    final leap = _gregorianLeap(gy);
    var days =
        365 * gy2 +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) -
        80 +
        gd +
        gDaysInMonth[gm - 1] +
        ((gm > 2 && leap) ? 1 : 0);
    jy += 33 * (days ~/ 12053);
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
    final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
    return (jy, jm, jd);
  }

  static bool _gregorianLeap(int year) =>
      (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

  /// Formats a date for display. Persian uses the Solar Hijri calendar.
  static String date(DateTime date, String language) {
    if (language == 'fa') {
      final (jy, jm, jd) = toJalali(date);
      return digits('$jd ${_monthNamesFa[jm - 1]} $jy', language);
    }
    final two = (int v) => v.toString().padLeft(2, '0');
    return digits('${date.year}/${two(date.month)}/${two(date.day)}', language);
  }

  static String time(DateTime time, String language) {
    String two(int v) => v.toString().padLeft(2, '0');
    return digits('${two(time.hour)}:${two(time.minute)}', language);
  }

  static String megabytes(num bytes, String language) {
    final mb = bytes / (1024 * 1024);
    final formatted = mb >= 100 ? mb.toStringAsFixed(0) : mb.toStringAsFixed(1);
    return digits(formatted, language);
  }
}
