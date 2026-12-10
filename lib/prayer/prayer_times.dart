import 'dart:math' as math;

/// حساب مواقيت الصلاة فلكيًا على الموبايل نفسه (معادلات PrayTimes)،
/// عشان المواقيت تشتغل من غير نت خالص ومن غير أي خدمة خارجية ممكن تقف.

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

const mainPrayers = [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];

class CalcMethod {
  final String id;
  final double fajrAngle;
  final double? ishaAngle;

  /// أم القرى بتحسب العشاء بعد المغرب بعدد دقايق ثابت مش بزاوية
  final int? ishaMinutes;

  const CalcMethod(this.id, this.fajrAngle, {this.ishaAngle, this.ishaMinutes});

  String get nameKey => 'method_$id';
}

const calcMethods = [
  CalcMethod('egypt', 19.5, ishaAngle: 17.5),
  CalcMethod('makkah', 18.5, ishaMinutes: 90),
  CalcMethod('mwl', 18, ishaAngle: 17),
  CalcMethod('karachi', 18, ishaAngle: 18),
  CalcMethod('isna', 15, ishaAngle: 15),
  CalcMethod('dubai', 18.2, ishaAngle: 18.2),
  CalcMethod('kuwait', 18, ishaAngle: 17.5),
];

CalcMethod methodById(String id) => calcMethods.firstWhere((m) => m.id == id, orElse: () => calcMethods.first);

class DayPrayerTimes {
  final DateTime date;
  final Map<Prayer, DateTime> times;
  const DayPrayerTimes(this.date, this.times);

  DateTime operator [](Prayer p) => times[p]!;
}

double _d2r(double d) => d * math.pi / 180;
double _r2d(double r) => r * 180 / math.pi;
double _fix(double a, double b) {
  a = a - b * (a / b).floorToDouble();
  return a < 0 ? a + b : a;
}

double _julian(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floorToDouble() + (30.6001 * (m + 1)).floorToDouble() + d + b - 1524.5;
}

/// [الميل، معادلة الزمن]
List<double> _sun(double jd) {
  final dd = jd - 2451545.0;
  final g = _fix(357.529 + 0.98560028 * dd, 360);
  final q = _fix(280.459 + 0.98564736 * dd, 360);
  final l = _fix(q + 1.915 * math.sin(_d2r(g)) + 0.020 * math.sin(_d2r(2 * g)), 360);
  final e = 23.439 - 0.00000036 * dd;
  final ra = _r2d(math.atan2(math.cos(_d2r(e)) * math.sin(_d2r(l)), math.cos(_d2r(l)))) / 15;
  final eqt = q / 15 - _fix(ra, 24);
  final decl = _r2d(math.asin(math.sin(_d2r(e)) * math.sin(_d2r(l))));
  return [decl, eqt];
}

DayPrayerTimes calculatePrayerTimes({
  required DateTime date,
  required double lat,
  required double lng,
  required CalcMethod method,
  bool hanafiAsr = false,
}) {
  final day = DateTime(date.year, date.month, date.day);
  // فرق التوقيت بنحسبه عند الضهر عشان يوم تغيير التوقيت الصيفي مايلخبطش الفجر
  final tz = day.add(const Duration(hours: 12)).timeZoneOffset.inMinutes / 60.0;
  final jd = _julian(day.year, day.month, day.day) - lng / (15 * 24);

  double midDay(double t) => _fix(12 - _sun(jd + t)[1], 24);

  double sunAngleTime(double angle, double t, {bool ccw = false}) {
    final decl = _sun(jd + t)[0];
    final noon = midDay(t);
    var x = (-math.sin(_d2r(angle)) - math.sin(_d2r(decl)) * math.sin(_d2r(lat))) /
        (math.cos(_d2r(decl)) * math.cos(_d2r(lat)));
    x = x.clamp(-1.0, 1.0); // في البلاد البعيدة عن خط الاستواء الزاوية ممكن ماتتحققش
    final tt = _r2d(math.acos(x)) / 15;
    return noon + (ccw ? -tt : tt);
  }

  double asrTime(double factor, double t) {
    final decl = _sun(jd + t)[0];
    final angle = -_r2d(math.atan(1 / (factor + math.tan(_d2r((lat - decl).abs())))));
    return sunAngleTime(angle, t);
  }

  final raw = <Prayer, double>{
    Prayer.fajr: sunAngleTime(method.fajrAngle, 5 / 24, ccw: true),
    Prayer.sunrise: sunAngleTime(0.833, 6 / 24, ccw: true),
    Prayer.dhuhr: midDay(12 / 24),
    Prayer.asr: asrTime(hanafiAsr ? 2 : 1, 13 / 24),
    Prayer.maghrib: sunAngleTime(0.833, 18 / 24),
  };
  raw[Prayer.isha] = method.ishaMinutes != null
      ? raw[Prayer.maghrib]! + method.ishaMinutes! / 60
      : sunAngleTime(method.ishaAngle!, 18 / 24);

  final result = <Prayer, DateTime>{};
  for (final e in raw.entries) {
    final hours = e.value + tz - lng / 15;
    result[e.key] = day.add(Duration(minutes: (hours * 60).round()));
  }
  return DayPrayerTimes(day, result);
}

class NextPrayer {
  final Prayer prayer;
  final DateTime time;
  const NextPrayer(this.prayer, this.time);
}

NextPrayer nextPrayerFrom(DayPrayerTimes today, DayPrayerTimes tomorrow, DateTime now) {
  for (final p in mainPrayers) {
    if (today[p].isAfter(now)) return NextPrayer(p, today[p]);
  }
  return NextPrayer(Prayer.fajr, tomorrow[Prayer.fajr]);
}
