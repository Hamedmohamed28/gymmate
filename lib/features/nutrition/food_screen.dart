import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../../core/db.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

class FoodScreen extends ConsumerStatefulWidget {
  const FoodScreen({super.key, required this.day, required this.meal});
  final String day;
  final String meal;

  @override
  ConsumerState<FoodScreen> createState() => _FoodState();
}

class _FoodState extends ConsumerState<FoodScreen> {
  final _q = TextEditingController();
  List<DbRow>? _foods;
  String? _error;
  late String _day = widget.day.isEmpty ? dayKey(DateTime.now()) : widget.day;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(dbProvider).foods(q: _q.text);
      if (mounted) setState(() { _foods = r; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Macros _perServing(DbRow f) => Macros(
      (f['kcal'] as num).toDouble(),
      (f['protein'] as num).toDouble(),
      (f['carbs'] as num).toDouble(),
      (f['fat'] as num).toDouble());

  Future<void> _logDialog(DbRow food) async {
    final size = (food['serving_size'] as num).toDouble();
    final amount = TextEditingController(text: fmtNum(size));
    var meal = widget.meal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) {
          final a = parseNum(amount.text);
          final valid = a != null && a > 0 && a <= 10000;
          final m = valid
              ? macrosForAmount(perServing: _perServing(food), servingSize: size, amount: a)
              : null;
          return AlertDialog(
            title: Text(food['name'] as String),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: dec(context.tr('الكمية', 'Amount'), suffix: '${food['serving_unit']}')
                      .copyWith(errorText: valid ? null : context.tr('أدخل كمية بين 0.1 و 10000', 'Enter 0.1–10000')),
                  onChanged: (_) => set(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: meal,
                  decoration: dec(context.tr('الوجبة', 'Meal')),
                  items: [
                    for (final k in meals)
                      DropdownMenuItem(value: k, child: Text(lbl(context, mealLabels, k)))
                  ],
                  onChanged: (v) => set(() => meal = v ?? meal),
                ),
                const SizedBox(height: 12),
                Text(m == null
                    ? '—'
                    : '${fmtNum(m.kcal, 0)} ${context.tr('سعرة', 'kcal')} · '
                        'P ${fmtNum(m.protein)} · C ${fmtNum(m.carbs)} · F ${fmtNum(m.fat)}'),
                const SizedBox(height: 4),
                Text(
                  '${context.tr('المصدر', 'Source')}: ${lbl(context, sourceLabels, food['source'] as String)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(d, false),
                  child: Text(context.tr('إلغاء', 'Cancel'))),
              FilledButton(
                  onPressed: valid ? () => Navigator.pop(d, true) : null,
                  child: Text(context.tr('إضافة', 'Add'))),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    final amt = parseNum(amount.text)!;
    final macros = macrosForAmount(perServing: _perServing(food), servingSize: size, amount: amt);
    await ref.read(dbProvider).addFoodLog(
        day: _day, meal: meal, food: food, amount: amt, macros: macros);
    ref.invalidate(foodLogsProvider);
    if (mounted) snack(context, context.tr('تمت الإضافة', 'Added'));
  }

  Future<void> _customDialog() async {
    final name = TextEditingController();
    final size = TextEditingController(text: '100');
    final kcal = TextEditingController();
    final prot = TextEditingController();
    final carb = TextEditingController();
    final fat = TextEditingController();
    var unit = 'g';
    final key = GlobalKey<FormState>();
    Widget numField(TextEditingController c, String label, double max, {bool opt = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextFormField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: dec(label),
            validator: (v) => numValidator(context, v, 0, max, optional: opt),
          ),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text(context.tr('أكل مخصص', 'Custom food')),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: name,
                    decoration: dec(context.tr('الاسم', 'Name')),
                    validator: (v) => (v ?? '').trim().isEmpty ? context.tr('مطلوب', 'Required') : null,
                  ),
                ),
                Row(children: [
                  Expanded(child: numField(size, context.tr('حجم الحصة', 'Serving size'), 10000)),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: unit,
                    items: const [
                      DropdownMenuItem(value: 'g', child: Text('g')),
                      DropdownMenuItem(value: 'ml', child: Text('ml')),
                    ],
                    onChanged: (v) => set(() => unit = v ?? unit),
                  ),
                ]),
                numField(kcal, context.tr('سعرات للحصة', 'Calories per serving'), 5000),
                numField(prot, context.tr('بروتين (g)', 'Protein (g)'), 500),
                numField(carb, context.tr('كارب (g)', 'Carbs (g)'), 500),
                numField(fat, context.tr('دهون (g)', 'Fat (g)'), 500),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(context.tr('إلغاء', 'Cancel'))),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(d, true);
              },
              child: Text(context.tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final s = parseNum(size.text)!;
    if (s <= 0) {
      snack(context, context.tr('حجم الحصة لازم يكون أكبر من صفر', 'Serving size must be above zero'));
      return;
    }
    await ref.read(dbProvider).addCustomFood(name.text.trim(), s, unit,
        parseNum(kcal.text)!, parseNum(prot.text)!, parseNum(carb.text)!, parseNum(fat.text)!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final foods = _foods;
    return Scaffold(
      appBar: AppBar(title: Text('${context.tr('إضافة أكل', 'Add food')} · $_day')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _customDialog,
        icon: const Icon(Icons.add),
        label: Text(context.tr('أكل مخصص', 'Custom food')),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _q,
            decoration: dec(context.tr('ابحث عن أكل', 'Search food'))
                .copyWith(prefixIcon: const Icon(Icons.search)),
            onChanged: (_) => _load(),
          ),
        ),
        Expanded(
          child: _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : foods == null
                  ? const Center(child: CircularProgressIndicator())
                  : foods.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off,
                          title: context.tr('مفيش نتائج', 'No results'),
                          message: context.tr('جرّب إضافة أكل مخصص.', 'Try adding a custom food.'))
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: foods.length,
                          itemBuilder: (c, i) {
                            final f = foods[i];
                            return ListTile(
                              title: Text(f['name'] as String),
                              subtitle: Text(
                                  '${fmtNum((f['serving_size'] as num).toDouble())} ${f['serving_unit']}: '
                                  '${fmtNum((f['kcal'] as num).toDouble(), 0)} ${context.tr('سعرة', 'kcal')} · '
                                  'P ${fmtNum((f['protein'] as num).toDouble())} '
                                  'C ${fmtNum((f['carbs'] as num).toDouble())} '
                                  'F ${fmtNum((f['fat'] as num).toDouble())} · '
                                  '${lbl(context, sourceLabels, f['source'] as String)}'),
                              onTap: () => _logDialog(f),
                            );
                          },
                        ),
        ),
      ]),
    );
  }
}
