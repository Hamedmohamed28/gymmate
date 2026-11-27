import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/calc.dart';
import '../../core/db.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';
import '../progress/progress_screen.dart';
import '../workout/workout_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final plan = ref.watch(activePlanProvider).valueOrNull;
    final unfinished = ref.watch(unfinishedSessionProvider).valueOrNull;
    final today = dayKey(DateTime.now());
    final logs = ref.watch(foodLogsProvider(today)).valueOrNull ?? const <DbRow>[];
    final water = ref.watch(waterProvider(today)).valueOrNull ?? 0;
    final dates = ref.watch(sessionDatesProvider).valueOrNull ?? const <DateTime>[];
    final weights = ref.watch(measurementsProvider('weight')).valueOrNull ?? const <DbRow>[];
    final imperial = ref.watch(unitsImperialProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GymMate'),
        actions: [
          IconButton(
            tooltip: context.tr('مكتبة التمارين', 'Exercise library'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.push('/library'),
          ),
          IconButton(
            tooltip: context.tr('الإعدادات', 'Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: '$e', onRetry: () => ref.invalidate(profileProvider)),
        data: (profile) {
          if (profile == null) {
            return EmptyState(
              icon: Icons.person_outline,
              title: context.tr('أكمل إعداد ملفك الشخصي', 'Finish setting up your profile'),
              action: FilledButton(
                  onPressed: () => context.go('/onboarding'),
                  child: Text(context.tr('ابدأ الإعداد', 'Start setup'))),
            );
          }
          final name = profile['display_name'] as String?;
          final totals = sumMacros(logs.map(macrosOf));
          final weekAgo = DateTime.now().subtract(const Duration(days: 7));
          final weekDays = distinctDays(dates.where((d) => d.isAfter(weekAgo)));
          final targetDays = profile['days_per_week'] as int;
          final kcalTarget = (profile['kcal_target'] as num?)?.toDouble();
          final protTarget = (profile['protein_target'] as num?)?.toDouble();
          final carbTarget = (profile['carbs_target'] as num?)?.toDouble();
          final fatTarget = (profile['fat_target'] as num?)?.toDouble();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                name == null
                    ? context.tr('أهلًا 👋', 'Hello 👋')
                    : context.tr('أهلًا يا $name 👋', 'Hello, $name 👋'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              _workoutCard(context, ref, plan, unfinished),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.tr('التغذية اليوم', 'Nutrition today'),
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      kcalTarget == null
                          ? '${fmtNum(totals.kcal, 0)} ${context.tr('سعرة', 'kcal')}'
                          : '${fmtNum(totals.kcal, 0)} / ${fmtNum(kcalTarget, 0)} ${context.tr('سعرة', 'kcal')}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (kcalTarget != null && kcalTarget > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(
                            value: (totals.kcal / kcalTarget).clamp(0.0, 1.0).toDouble()),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '${context.tr('بروتين', 'Protein')} ${fmtNum(totals.protein, 0)}'
                      '${protTarget == null ? '' : '/${fmtNum(protTarget, 0)}'} g · '
                      '${context.tr('كارب', 'Carbs')} ${fmtNum(totals.carbs, 0)}'
                      '${carbTarget == null ? '' : '/${fmtNum(carbTarget, 0)}'} g · '
                      '${context.tr('دهون', 'Fat')} ${fmtNum(totals.fat, 0)}'
                      '${fatTarget == null ? '' : '/${fmtNum(fatTarget, 0)}'} g',
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('إضافة أكل', 'Add food')),
                      onPressed: () async {
                        await context.push('/food?day=$today&meal=${mealByHour()}');
                        if (context.mounted) invalidateData(ref);
                      },
                    ),
                  ]),
                ),
              ),
              Row(children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(context.tr('المياه', 'Water'),
                            style: Theme.of(context).textTheme.labelMedium),
                        Text('$water ${context.tr('مل', 'ml')}',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.local_drink_outlined),
                          label: const Text('+250'),
                          onPressed: () async {
                            await ref.read(dbProvider).addWater(250);
                            ref.invalidate(waterProvider);
                          },
                        ),
                      ]),
                    ),
                  ),
                ),
                Expanded(
                  child: MetricCard(
                    label: context.tr('آخر وزن مسجّل', 'Latest weight'),
                    value: weights.isEmpty
                        ? '—'
                        : fmtWeight((weights.last['value'] as num).toDouble(), imperial),
                    sub: weights.isEmpty ? context.tr('لسه مفيش قياسات', 'No records yet') : weights.last['day'] as String,
                  ),
                ),
              ]),
              MetricCard(
                label: context.tr('التزامك آخر 7 أيام', 'Last 7 days'),
                value: context.tr('$weekDays من $targetDays أيام تمرين', '$weekDays of $targetDays workout days'),
                sub: context.tr('الهدف إرشادي فقط، ومفيش مشكلة لو اتغيّر.',
                    'The target is a guide only; it is fine to adjust.'),
              ),
              SectionHeader(context.tr('إجراءات سريعة', 'Quick actions')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ActionChip(
                  avatar: const Icon(Icons.monitor_weight_outlined, size: 18),
                  label: Text(context.tr('أضف وزن', 'Add weight')),
                  onPressed: () => showMeasurementDialog(context, ref, type: 'weight'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.restaurant_outlined, size: 18),
                  label: Text(context.tr('أضف وجبة', 'Add meal')),
                  onPressed: () async {
                    await context.push('/food?day=$today&meal=${mealByHour()}');
                    if (context.mounted) invalidateData(ref);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.local_drink_outlined, size: 18),
                  label: Text(context.tr('سجّل مياه', 'Log water')),
                  onPressed: () async {
                    await ref.read(dbProvider).addWater(250);
                    ref.invalidate(waterProvider);
                  },
                ),
              ]),
            ],
          );
        },
      ),
    );
  }

  Widget _workoutCard(BuildContext context, WidgetRef ref, Plan? plan, DbRow? unfinished) {
    final theme = Theme.of(context).textTheme;
    Widget body;
    if (unfinished != null) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('جلسة قيد التنفيذ', 'Workout in progress'), style: theme.titleMedium),
        Text('${unfinished['day_name'] ?? ''}'),
        const SizedBox(height: 8),
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: Text(context.tr('استكمال', 'Resume')),
          onPressed: () async {
            await context.push('/session/${unfinished['id']}');
            if (context.mounted) invalidateData(ref);
          },
        ),
      ]);
    } else if (plan == null) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('لا توجد خطة تدريب بعد', 'No workout plan yet'), style: theme.titleMedium),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () => context.go('/workout'),
          child: Text(context.tr('إنشاء خطة', 'Create a plan')),
        ),
      ]);
    } else {
      final day = plan.dayFor(DateTime.now().weekday);
      if (day == null) {
        body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('النهارده يوم راحة', 'Rest day today'), style: theme.titleMedium),
          Text(context.tr('الراحة جزء من التقدم.', 'Rest is part of progress.')),
        ]);
      } else {
        body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('تمرين النهارده', "Today's workout"), style: theme.labelMedium),
          Text(day.name, style: theme.titleMedium),
          Text(context.tr('${day.exercises.length} تمارين', '${day.exercises.length} exercises')),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: Text(context.tr('ابدأ التمرين', 'Start workout')),
            onPressed: () => startWorkout(context, ref, plan, day),
          ),
        ]);
      }
    }
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: body)));
  }
}
