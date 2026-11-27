import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../../core/db.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

/// إضافة/تعديل قياس. القيمة بتتخزن بالوحدة الأساسية (kg/cm/%) وبتتعرض بوحدة المستخدم.
Future<void> showMeasurementDialog(BuildContext context, WidgetRef ref,
    {String type = 'weight', DbRow? existing}) async {
  final imperial = ref.read(unitsImperialProvider);
  var t = existing == null ? type : existing['type'] as String;
  final value = TextEditingController(
      text: existing == null
          ? ''
          : fmtNum(toDisplay(t, (existing['value'] as num).toDouble(), imperial)));
  final note = TextEditingController(text: (existing?['note'] as String?) ?? '');
  var date = existing == null ? DateTime.now() : DateTime.parse(existing['day'] as String);
  final key = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, set) => AlertDialog(
        title: Text(existing == null
            ? context.tr('قياس جديد', 'New measurement')
            : context.tr('تعديل القياس', 'Edit measurement')),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: t,
                decoration: dec(context.tr('النوع', 'Type')),
                items: [
                  for (final m in measureTypes)
                    DropdownMenuItem(value: m, child: Text(lbl(context, measureLabels, m)))
                ],
                onChanged: existing != null ? null : (v) => set(() => t = v ?? t),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: dec(context.tr('القيمة', 'Value'), suffix: unitOf(t, imperial)),
                validator: (v) => t == 'body_fat'
                    ? numValidator(context, v, 2, 70)
                    : (t == 'weight'
                        ? numValidator(context, v, imperial ? 44 : 20, imperial ? 880 : 400)
                        : numValidator(context, v, imperial ? 2 : 5, imperial ? 100 : 250)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(dayKey(date)),
                onPressed: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (p != null) set(() => date = p);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: note,
                decoration: dec(t == 'body_fat'
                    ? context.tr('طريقة القياس / ملاحظة', 'Method / note')
                    : context.tr('ملاحظة (اختياري)', 'Note (optional)')),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('قِس في ظروف متشابهة (نفس الوقت والحالة) لنتائج أوضح. القياس اختياري.',
                    'Measure under similar conditions for clearer trends. Measuring is optional.'),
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
    ),
  );
  if (ok != true || !context.mounted) return;
  final v = fromDisplay(t, parseNum(value.text)!, imperial);
  final n = note.text.trim().isEmpty ? null : note.text.trim();
  final db = ref.read(dbProvider);
  if (existing == null) {
    await db.addMeasurement(t, v, dayKey(date), n);
  } else {
    await db.updateMeasurement(existing['id'] as int, v, dayKey(date), n);
  }
  ref.invalidate(measurementsProvider);
}

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressState();
}

class _ProgressState extends ConsumerState<ProgressScreen> {
  String _type = 'weight';
  int _range = 90; // 0 = all

  static const _ranges = [7, 30, 90, 180, 365, 0];

  String _rangeLabel(int r) => r == 0
      ? context.tr('الكل', 'All')
      : (r == 7
          ? context.tr('7 أيام', '7d')
          : r == 30
              ? context.tr('30 يوم', '30d')
              : r == 90
                  ? context.tr('90 يوم', '90d')
                  : r == 180
                      ? context.tr('6 شهور', '6m')
                      : context.tr('سنة', '1y'));

  @override
  Widget build(BuildContext context) {
    final imperial = ref.watch(unitsImperialProvider);
    final async = ref.watch(measurementsProvider(_type));
    final dates = ref.watch(sessionDatesProvider).valueOrNull ?? const <DateTime>[];
    final unit = unitOf(_type, imperial);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('التقدم', 'Progress'))),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(context.tr('قياس', 'Measurement')),
        onPressed: () => showMeasurementDialog(context, ref, type: _type),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: '$e', onRetry: () => ref.invalidate(measurementsProvider)),
        data: (all) {
          final cutoff = _range == 0
              ? null
              : DateTime.now().subtract(Duration(days: _range));
          final pts = all.where((r) {
            if (cutoff == null) return true;
            return !DateTime.parse(r['day'] as String).isBefore(cutoff);
          }).toList();
          final sessionsInRange =
              dates.where((d) => cutoff == null || d.isAfter(cutoff)).length;
          final vals = pts
              .map((r) => toDisplay(_type, (r['value'] as num).toDouble(), imperial))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              SizedBox(
                height: 48,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final m in measureTypes)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(lbl(context, measureLabels, m)),
                        selected: _type == m,
                        onSelected: (_) => setState(() => _type = m),
                      ),
                    ),
                ]),
              ),
              Wrap(spacing: 8, children: [
                for (final r in _ranges)
                  ChoiceChip(
                    label: Text(_rangeLabel(r)),
                    selected: _range == r,
                    onSelected: (_) => setState(() => _range = r),
                  ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: MetricCard(
                    label: context.tr('آخر قيمة', 'Latest'),
                    value: vals.isEmpty ? '—' : '${fmtNum(vals.last)} $unit',
                  ),
                ),
                Expanded(
                  child: MetricCard(
                    label: context.tr('التغيّر في الفترة', 'Change in range'),
                    value: vals.length < 2
                        ? '—'
                        : '${vals.last - vals.first >= 0 ? '+' : ''}${fmtNum(vals.last - vals.first)} $unit',
                  ),
                ),
                Expanded(
                  child: MetricCard(
                    label: context.tr('جلسات تمرين', 'Workouts'),
                    value: '$sessionsInRange',
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              if (pts.length < 2)
                SizedBox(
                  height: 200,
                  child: EmptyState(
                    icon: Icons.show_chart,
                    title: context.tr('محتاج قياسين على الأقل لعرض الرسم', 'Need at least 2 records to show a chart'),
                    message: context.tr('اضغط "قياس" لإضافة قيمة.', 'Tap "Measurement" to add a value.'),
                  ),
                )
              else
                _chart(context, pts, vals, unit),
              SectionHeader(context.tr('السجل', 'History')),
              if (pts.isEmpty)
                Text(context.tr('مفيش قياسات في الفترة دي.', 'No records in this range.')),
              for (final r in pts.reversed)
                Card(
                  child: ListTile(
                    title: Text(
                        '${fmtNum(toDisplay(_type, (r['value'] as num).toDouble(), imperial))} $unit'),
                    subtitle: Text(
                        '${r['day']}${(r['note'] as String?) == null ? '' : ' · ${r['note']}'}'),
                    onTap: () => showMeasurementDialog(context, ref, existing: r),
                    trailing: IconButton(
                      tooltip: context.tr('حذف', 'Delete'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await confirm(
                            context,
                            context.tr('حذف القياس؟', 'Delete measurement?'),
                            '${r['day']}',
                            ok: context.tr('حذف', 'Delete'));
                        if (!ok || !context.mounted) return;
                        await ref.read(dbProvider).deleteMeasurement(r['id'] as int);
                        ref.invalidate(measurementsProvider);
                      },
                    ),
                  ),
                ),
              Text(
                context.tr('الرسم مبني على قياساتك فقط، من غير تعبئة لبيانات ناقصة ولا استنتاج لتركيب الجسم.',
                    'Charts use only your records: no gap-filling and no body-composition inference.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chart(BuildContext context, List<DbRow> pts, List<double> vals, String unit) {
    final first = DateTime.parse(pts.first['day'] as String);
    final spots = <FlSpot>[
      for (var i = 0; i < pts.length; i++)
        FlSpot(DateTime.parse(pts[i]['day'] as String).difference(first).inDays.toDouble(), vals[i]),
    ];
    final spanDays = math.max(1.0, spots.last.x);
    final lo = vals.reduce(math.min);
    final hi = vals.reduce(math.max);
    final pad = hi == lo ? 1.0 : (hi - lo) * 0.15;
    final interval = math.max(1.0, (spanDays / 4).roundToDouble());
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
            child: Text('${lbl(context, measureLabels, _type)} ($unit)',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          SizedBox(
            height: 220,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: LineChart(LineChartData(
                minY: lo - pad,
                maxY: hi + pad,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                  ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (v, meta) =>
                          Text(fmtNum(v), style: const TextStyle(fontSize: 10)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: interval,
                      reservedSize: 28,
                      getTitlesWidget: (v, meta) {
                        final d = first.add(Duration(days: v.round()));
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${d.day}/${d.month}', style: const TextStyle(fontSize: 10)),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: const LineTouchData(enabled: true),
              )),
            ),
          ),
        ]),
      ),
    );
  }
}
