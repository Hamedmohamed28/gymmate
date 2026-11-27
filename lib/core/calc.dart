/// منطق الدومين الصافي (بدون Flutter) علشان يتختبر بسهولة.

class Macros {
  const Macros(this.kcal, this.protein, this.carbs, this.fat);
  final double kcal, protein, carbs, fat;
  static const zero = Macros(0, 0, 0, 0);
  Macros operator +(Macros o) =>
      Macros(kcal + o.kcal, protein + o.protein, carbs + o.carbs, fat + o.fat);
  Macros scale(double f) => Macros(kcal * f, protein * f, carbs * f, fat * f);
}

/// قيم الماكروز للكمية المأكولة = قيم الحصة × (الكمية ÷ حجم الحصة). يدعم كميات كسرية.
Macros macrosForAmount({
  required Macros perServing,
  required double servingSize,
  required double amount,
}) {
  if (servingSize <= 0) throw ArgumentError('servingSize must be > 0');
  return perServing.scale(amount / servingSize);
}

Macros sumMacros(Iterable<Macros> items) =>
    items.fold(Macros.zero, (a, b) => a + b);

// ---- الوحدات ----
const _lbPerKg = 2.2046226218;
double kgToLb(double kg) => kg * _lbPerKg;
double lbToKg(double lb) => lb / _lbPerKg;
double cmToIn(double cm) => cm / 2.54;
double inToCm(double i) => i * 2.54;

const measureTypes = [
  'weight',
  'waist',
  'chest',
  'arm',
  'thigh',
  'shoulder',
  'body_fat'
];

/// الوحدة المخزّنة داخليًا: kg للوزن، % لدهون الجسم، cm لباقي القياسات.
String canonicalUnit(String type) =>
    type == 'weight' ? 'kg' : (type == 'body_fat' ? '%' : 'cm');

String unitOf(String type, bool imperial) {
  final u = canonicalUnit(type);
  if (!imperial) return u;
  return u == 'kg' ? 'lb' : (u == 'cm' ? 'in' : u);
}

double toDisplay(String type, double v, bool imperial) {
  if (!imperial) return v;
  final u = canonicalUnit(type);
  return u == 'kg' ? kgToLb(v) : (u == 'cm' ? cmToIn(v) : v);
}

double fromDisplay(String type, double v, bool imperial) {
  if (!imperial) return v;
  final u = canonicalUnit(type);
  return u == 'kg' ? lbToKg(v) : (u == 'cm' ? inToCm(v) : v);
}

// ---- التمرين ----
class LoggedSet {
  const LoggedSet(
      {required this.weightKg, required this.reps, required this.completed});
  final double weightKg;
  final int reps;
  final bool completed;
}

/// الحجم = مجموع (الوزن × التكرارات) للمجموعات المكتملة اللي وزنها > 0.
/// مجموعات وزن الجسم (وزن 0) مش بتتحسب. الحجم لوحده مش مقياس كامل للتقدم.
double totalVolume(Iterable<LoggedSet> sets) => sets
    .where((s) => s.completed && s.reps > 0 && s.weightKg > 0)
    .fold(0.0, (a, s) => a + s.weightKg * s.reps);

/// مدة الجلسة = النهاية − البداية − وقت الإيقاف المؤقت (لو متتبّع).
Duration sessionDuration(DateTime start, DateTime end,
    {int pausedSeconds = 0}) {
  final d = end.difference(start) - Duration(seconds: pausedSeconds);
  return d.isNegative ? Duration.zero : d;
}

String fmtDuration(Duration d) {
  final h = d.inHours;
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '${d.inMinutes}:$s';
}

// ---- تواريخ ----
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int distinctDays(Iterable<DateTime> dates) => dates.map(dayKey).toSet().length;

// ---- إدخال الأرقام ----
String normalizeDigits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var out = s;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(ar[i], '$i');
  }
  return out.replaceAll('٫', '.').replaceAll('٬', '');
}

double? parseNum(String s) =>
    double.tryParse(normalizeDigits(s).trim().replaceAll(',', '.'));

enum NumCheck { ok, empty, invalid, outOfRange }

NumCheck checkNumber(String? raw,
    {required double min, required double max, bool optional = false}) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return optional ? NumCheck.ok : NumCheck.empty;
  final v = parseNum(t);
  if (v == null) return NumCheck.invalid;
  if (v < min || v > max) return NumCheck.outOfRange;
  return NumCheck.ok;
}

String fmtNum(double v, [int decimals = 1]) {
  final r = double.parse(v.toStringAsFixed(decimals));
  return r == r.roundToDouble()
      ? r.toInt().toString()
      : r.toStringAsFixed(decimals);
}

String fmtWeight(double kg, bool imperial) =>
    '${fmtNum(imperial ? kgToLb(kg) : kg)} ${imperial ? 'lb' : 'kg'}';
