import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/calc.dart';
import '../../core/db.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  Future<void> _editTargets(BuildContext context, WidgetRef ref, DbRow? p) async {
    String init(String k) {
      final v = (p?[k] as num?)?.toDouble();
      return v == null ? '' : fmtNum(v, 0);
    }

    final kcal = TextEditingController(text: init('kcal_target'));
    final prot = TextEditingController(text: init('protein_target'));
    final carb = TextEditingController(text: init('carbs_target'));
    final fat = TextEditingController(text: init('fat_target'));
    final key = GlobalKey<FormState>();
    Widget field(TextEditingController c, String label, double max) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextFormField(
            controller: c,
            keyboardType: TextInputType.number,
            decoration: dec(label),
            validator: (v) => numValidator(context, v, 0, max, optional: true),
          ),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(context.tr('أهدافك اليومية (اختيارية)', 'Daily targets (optional)')),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              field(kcal, context.tr('السعرات', 'Calories (kcal)'), 10000),
              field(prot, context.tr('بروتين (g)', 'Protein (g)'), 1000),
              field(carb, context.tr('كارب (g)', 'Carbs (g)'), 2000),
              field(fat, context.tr('دهون (g)', 'Fat (g)'), 1000),
              Text(
                context.tr('اتركها فاضية لو مش عايز هدف. دي أرقامك أنت، التطبيق مش بيحسبها لك طبيًا.',
                    'Leave empty for no target. These are your own numbers; the app does not compute medical targets.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
    );
    if (ok != true || !context.mounted) return;
    double? v(TextEditingController c) => c.text.trim().isEmpty ? null : parseNum(c.text);
    await ref.read(dbProvider).updateTargets(v(kcal), v(prot), v(carb), v(fat));
    ref.invalidate(profileProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(selectedDayProvider);
    final key = dayKey(date);
    final logsAsync = ref.watch(foodLogsProvider(key));
    final profile = ref.watch(profileProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('التغذية', 'Nutrition')),
        actions: [
          IconButton(
            tooltip: context.tr('الأهداف', 'Targets'),
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editTargets(context, ref, profile),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(context.tr('إضافة أكل', 'Add food')),
        onPressed: () async {
          await context.push('/food?day=$key&meal=${mealByHour()}');
          if (context.mounted) ref.invalidate(foodLogsProvider);
        },
      ),
      body: logsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: '$e', onRetry: () => ref.invalidate(foodLogsProvider)),
        data: (logs) {
          final totals = sumMacros(logs.map(macrosOf));
          double? t(String k) => (profile?[k] as num?)?.toDouble();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Row(children: [
                IconButton(
                  tooltip: context.tr('اليوم السابق', 'Previous day'),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => ref.read(selectedDayProvider.notifier).state =
                      date.subtract(const Duration(days: 1)),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) ref.read(selectedDayProvider.notifier).state = picked;
                    },
                    child: Text(
                      key == dayKey(DateTime.now()) ? '${context.tr('اليوم', 'Today')} · $key' : key,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('اليوم التالي', 'Next day'),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => ref.read(selectedDayProvider.notifier).state =
                      date.add(const Duration(days: 1)),
                ),
              ]),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    _MacroRow(context.tr('السعرات', 'Calories'), totals.kcal, t('kcal_target'), context.tr('سعرة', 'kcal')),
                    _MacroRow(context.tr('بروتين', 'Protein'), totals.protein, t('protein_target'), 'g'),
                    _MacroRow(context.tr('كارب', 'Carbs'), totals.carbs, t('carbs_target'), 'g'),
                    _MacroRow(context.tr('دهون', 'Fat'), totals.fat, t('fat_target'), 'g'),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        context.tr('القيم تقديرية، والمتبقي للاسترشاد فقط ومش لازم تستهلكه بالكامل.',
                            'Values are estimates; "remaining" is a guide only and need not be eaten in full.'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ]),
                ),
              ),
              if (logs.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: EmptyState(
                    icon: Icons.restaurant_outlined,
                    title: context.tr('لا توجد وجبات مسجّلة لليوم ده', 'No meals logged for this day'),
                    message: context.tr('اضغط "إضافة أكل" لتسجيل أول وجبة.', 'Tap "Add food" to log your first meal.'),
                  ),
                ),
              for (final m in meals)
                if (logs.any((l) => l['meal'] == m)) ...[
                  SectionHeader(lbl(context, mealLabels, m)),
                  for (final l in logs.where((l) => l['meal'] == m))
                    Card(
                      child: ListTile(
                        title: Text(l['name'] as String),
                        subtitle: Text(
                            '${fmtNum((l['amount'] as num).toDouble())} ${l['unit']} · '
                            '${fmtNum((l['kcal'] as num).toDouble(), 0)} ${context.tr('سعرة', 'kcal')} · '
                            'P ${fmtNum((l['protein'] as num).toDouble(), 0)} '
                            'C ${fmtNum((l['carbs'] as num).toDouble(), 0)} '
                            'F ${fmtNum((l['fat'] as num).toDouble(), 0)}'),
                        onTap: () async {
                          final v = await promptNumber(context,
                              title: l['name'] as String,
                              label: '${context.tr('الكمية', 'Amount')} (${l['unit']})',
                              initial: (l['amount'] as num).toDouble(),
                              min: 0.1,
                              max: 10000);
                          if (v == null) return;
                          await ref.read(dbProvider).scaleFoodLog(l['id'] as int, v);
                          ref.invalidate(foodLogsProvider);
                        },
                        trailing: IconButton(
                          tooltip: context.tr('حذف', 'Delete'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await ref.read(dbProvider).deleteFoodLog(l['id'] as int);
                            ref.invalidate(foodLogsProvider);
                          },
                        ),
                      ),
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow(this.label, this.value, this.target, this.unit);
  final String label, unit;
  final double value;
  final double? target;

  @override
  Widget build(BuildContext context) {
    final tg = target;
    String extra = '';
    if (tg != null && tg > 0) {
      final diff = tg - value;
      extra = diff >= 0
          ? ' · ${context.tr('متبقي', 'left')} ${fmtNum(diff, 0)}'
          : ' · ${context.tr('فوق الهدف بـ', 'over by')} ${fmtNum(-diff, 0)}';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label: ${fmtNum(value, 0)}${tg == null ? '' : ' / ${fmtNum(tg, 0)}'} $unit$extra'),
        if (tg != null && tg > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LinearProgressIndicator(value: (value / tg).clamp(0.0, 1.0).toDouble()),
          ),
      ]),
    );
  }
}
