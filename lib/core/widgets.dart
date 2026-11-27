import 'package:flutter/material.dart';

import 'calc.dart';

extension TrX on BuildContext {
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';

  /// ترجمة مباشرة (عربي/إنجليزي). القرار موثّق في README.
  String tr(String ar, String en) => isAr ? ar : en;
}

InputDecoration dec(String label, {String? suffix, String? hint}) =>
    InputDecoration(
        labelText: label,
        suffixText: suffix,
        hintText: hint,
        border: const OutlineInputBorder());

void snack(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

// ---- تسميات ----
const goalLabels = <String, List<String>>{
  'muscle_gain': ['بناء عضلات', 'Muscle gain'],
  'fat_loss': ['خسارة دهون', 'Fat loss'],
  'recomposition': ['إعادة تركيب الجسم', 'Recomposition'],
  'fitness': ['لياقة عامة', 'General fitness'],
  'maintenance': ['محافظة', 'Maintenance'],
};
const experienceLabels = <String, List<String>>{
  'beginner': ['مبتدئ', 'Beginner'],
  'intermediate': ['متوسط', 'Intermediate'],
  'advanced': ['متقدم', 'Advanced'],
};
const equipmentLabels = <String, List<String>>{
  'gym': ['جيم كامل', 'Full gym'],
  'barbell': ['بار', 'Barbell'],
  'dumbbell': ['دمبل', 'Dumbbells'],
  'cable': ['كابل', 'Cables'],
  'machine': ['أجهزة', 'Machines'],
  'bodyweight': ['وزن الجسم', 'Bodyweight'],
};
const muscleLabels = <String, List<String>>{
  'chest': ['صدر', 'Chest'],
  'back': ['ظهر', 'Back'],
  'shoulders': ['أكتاف', 'Shoulders'],
  'biceps': ['باي', 'Biceps'],
  'triceps': ['تراي', 'Triceps'],
  'quads': ['فخذ أمامي', 'Quads'],
  'hamstrings': ['فخذ خلفي', 'Hamstrings'],
  'glutes': ['أرداف', 'Glutes'],
  'calves': ['سمانة', 'Calves'],
  'core': ['بطن / كور', 'Core'],
};
const mealLabels = <String, List<String>>{
  'breakfast': ['فطار', 'Breakfast'],
  'lunch': ['غدا', 'Lunch'],
  'dinner': ['عشا', 'Dinner'],
  'snack': ['سناك', 'Snack'],
};
const measureLabels = <String, List<String>>{
  'weight': ['الوزن', 'Weight'],
  'waist': ['الوسط', 'Waist'],
  'chest': ['الصدر', 'Chest'],
  'arm': ['الذراع', 'Arm'],
  'thigh': ['الفخذ', 'Thigh'],
  'shoulder': ['الكتف', 'Shoulder'],
  'body_fat': ['نسبة الدهون (اختياري)', 'Body fat % (optional)'],
};
const sourceLabels = <String, List<String>>{
  'seed_estimate': ['تقديري', 'Estimate'],
  'user': ['أدخلته أنت', 'User-entered'],
};

String lbl(BuildContext c, Map<String, List<String>> m, String key) {
  final v = m[key];
  if (v == null) return key;
  return c.isAr ? v[0] : v[1];
}

const meals = ['breakfast', 'lunch', 'dinner', 'snack'];

String mealByHour() {
  final h = DateTime.now().hour;
  if (h < 11) return 'breakfast';
  if (h < 16) return 'lunch';
  if (h < 21) return 'dinner';
  return 'snack';
}

const _wdAr = {
  1: 'الاثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس',
  5: 'الجمعة', 6: 'السبت', 7: 'الأحد',
};
const _wdEn = {
  1: 'Monday', 2: 'Tuesday', 3: 'Wednesday', 4: 'Thursday',
  5: 'Friday', 6: 'Saturday', 7: 'Sunday',
};

String weekdayName(BuildContext c, int w, {bool short = false}) {
  final full = c.isAr ? _wdAr[w]! : _wdEn[w]!;
  if (!short || c.isAr) return full;
  return full.substring(0, 3);
}

// ---- تحقق ----
String? numValidator(BuildContext c, String? raw, double min, double max,
    {bool optional = false}) {
  switch (checkNumber(raw, min: min, max: max, optional: optional)) {
    case NumCheck.ok:
      return null;
    case NumCheck.empty:
      return c.tr('مطلوب', 'Required');
    case NumCheck.invalid:
      return c.tr('رقم غير صالح', 'Invalid number');
    case NumCheck.outOfRange:
      return c.tr('القيمة بين ${fmtNum(min)} و ${fmtNum(max)}',
          'Value must be between ${fmtNum(min)} and ${fmtNum(max)}');
  }
}

// ---- حوارات ----
Future<bool> confirm(BuildContext c, String title, String msg, {String? ok}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(c.tr('إلغاء', 'Cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(ok ?? c.tr('تأكيد', 'Confirm'))),
      ],
    ),
  );
  return r ?? false;
}

Future<double?> promptNumber(BuildContext c,
    {required String title,
    required String label,
    double? initial,
    required double min,
    required double max}) {
  final ctrl = TextEditingController(text: initial == null ? '' : fmtNum(initial));
  String? err;
  return showDialog<double>(
    context: c,
    builder: (d) => StatefulBuilder(
      builder: (d, set) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: dec(label).copyWith(errorText: err),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(c.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final v = parseNum(ctrl.text);
              if (v == null || v < min || v > max) {
                set(() => err = c.tr(
                    'أدخل رقمًا بين ${fmtNum(min)} و ${fmtNum(max)}',
                    'Enter a number between ${fmtNum(min)} and ${fmtNum(max)}'));
                return;
              }
              Navigator.pop(d, v);
            },
            child: Text(c.tr('حفظ', 'Save')),
          ),
        ],
      ),
    ),
  );
}

// ---- عناصر ----
class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.error_outline,
        title: context.tr('حصل خطأ', 'Something went wrong'),
        message: message,
        action: FilledButton(
            onPressed: onRetry, child: Text(context.tr('إعادة المحاولة', 'Retry'))),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
        child: Row(children: [
          Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (trailing != null) trailing!,
        ]),
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, this.sub});
  final String label, value;
  final String? sub;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            if (sub != null) Text(sub!, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      );
}
