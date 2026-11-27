import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/calc.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/seed.dart';
import '../../core/widgets.dart';

/// بيبدأ (أو بيكمل) جلسة تمرين ويفتح شاشة الجلسة. بيتستخدم من الرئيسية والتمرين.
Future<void> startWorkout(
    BuildContext context, WidgetRef ref, Plan plan, PlanDay day) async {
  if (day.exercises.isEmpty) {
    snack(context, context.tr('أضف تمارين لهذا اليوم أولًا', 'Add exercises to this day first'));
    return;
  }
  final id = await ref.read(dbProvider).startOrResume(plan.name, day);
  if (!context.mounted) return;
  ref.invalidate(unfinishedSessionProvider);
  await context.push('/session/$id');
  if (!context.mounted) return;
  invalidateData(ref);
}

Future<void> chooseTemplate(BuildContext context, WidgetRef ref,
    {required bool hasPlan}) async {
  final t = await showModalBottomSheet<PlanTemplate>(
    context: context,
    builder: (sheet) => SafeArea(
      child: ListView(shrinkWrap: true, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
              context.tr('اختر قالب (اقتراح قابل للتعديل)', 'Pick a template (editable suggestion)'),
              style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final t in planTemplates)
          ListTile(
            title: Text(context.tr(t.ar, t.en)),
            subtitle: Text(context.tr('${t.days.length} أيام', '${t.days.length} days')),
            onTap: () => Navigator.pop(sheet, t),
          ),
      ]),
    ),
  );
  if (t == null || !context.mounted) return;
  if (hasPlan) {
    final ok = await confirm(
        context,
        context.tr('استبدال الخطة الحالية؟', 'Replace current plan?'),
        context.tr('هيتم حذف الخطة الحالية. سجل جلساتك السابقة هيفضل محفوظ.',
            'The current plan will be deleted. Your past session history is kept.'),
        ok: context.tr('استبدال', 'Replace'));
    if (!ok || !context.mounted) return;
  }
  await ref.read(dbProvider).createPlan(context.tr(t.ar, t.en), t.days);
  ref.invalidate(activePlanProvider);
}

class WorkoutScreen extends ConsumerWidget {
  const WorkoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(activePlanProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('التمرين', 'Workout')),
        actions: [
          IconButton(
            tooltip: context.tr('مكتبة التمارين', 'Exercise library'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.push('/library'),
          ),
        ],
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: '$e', onRetry: () => ref.invalidate(activePlanProvider)),
        data: (plan) => plan == null
            ? EmptyState(
                icon: Icons.event_note_outlined,
                title: context.tr('لا توجد خطة تدريب بعد', 'No workout plan yet'),
                message: context.tr('ابدأ بقالب جاهز أو خطة فارغة وعدّل عليها براحتك.',
                    'Start from a template or a blank plan and edit it freely.'),
                action: FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(context.tr('إنشاء خطة', 'Create plan')),
                  onPressed: () => chooseTemplate(context, ref, hasPlan: false),
                ),
              )
            : _PlanView(plan: plan),
      ),
    );
  }
}

class _PlanView extends ConsumerWidget {
  const _PlanView({required this.plan});
  final Plan plan;

  Future<void> _addDay(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    var weekday = DateTime.now().weekday;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text(context.tr('يوم تمرين جديد', 'New workout day')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: dec(context.tr('اسم اليوم', 'Day name'))),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: weekday,
              decoration: dec(context.tr('يوم الأسبوع', 'Weekday')),
              items: [
                for (var w = 1; w <= 7; w++)
                  DropdownMenuItem(value: w, child: Text(weekdayName(context, w)))
              ],
              onChanged: (v) => set(() => weekday = v ?? weekday),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(context.tr('إلغاء', 'Cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(d, name.text.trim().isNotEmpty),
                child: Text(context.tr('إضافة', 'Add'))),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(dbProvider).addDay(plan.id, name.text.trim(), weekday, plan.days.length);
    ref.invalidate(activePlanProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unfinished = ref.watch(unfinishedSessionProvider).valueOrNull;
    final recent = ref.watch(recentSessionsProvider).valueOrNull ?? const <SessionSummary>[];
    final imperial = ref.watch(unitsImperialProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(child: Text(plan.name, style: Theme.of(context).textTheme.titleLarge)),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'new') {
                await chooseTemplate(context, ref, hasPlan: true);
              } else if (v == 'delete') {
                final ok = await confirm(
                    context,
                    context.tr('حذف الخطة؟', 'Delete plan?'),
                    context.tr('السجل التاريخي هيفضل محفوظ.', 'Your history is kept.'),
                    ok: context.tr('حذف', 'Delete'));
                if (!ok || !context.mounted) return;
                await ref.read(dbProvider).deletePlan(plan.id);
                ref.invalidate(activePlanProvider);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'new', child: Text(context.tr('خطة جديدة من قالب', 'New plan from template'))),
              PopupMenuItem(value: 'delete', child: Text(context.tr('حذف الخطة', 'Delete plan'))),
            ],
          ),
        ]),
        if (unfinished != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(context.tr('جلسة قيد التنفيذ', 'Session in progress')),
              subtitle: Text('${unfinished['day_name'] ?? ''}'),
              trailing: FilledButton(
                onPressed: () async {
                  await context.push('/session/${unfinished['id']}');
                  if (context.mounted) invalidateData(ref);
                },
                child: Text(context.tr('استكمال', 'Resume')),
              ),
            ),
          ),
        const SizedBox(height: 8),
        _WeekStrip(plan: plan),
        const SizedBox(height: 8),
        for (final d in plan.days) _DayCard(plan: plan, day: d),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: Text(context.tr('إضافة يوم', 'Add day')),
          onPressed: () => _addDay(context, ref),
        ),
        SectionHeader(context.tr('آخر الجلسات', 'Recent sessions')),
        if (recent.isEmpty)
          Text(context.tr('لسه مفيش جلسات مكتملة.', 'No completed sessions yet.'))
        else
          for (final s in recent)
            Card(
              child: ListTile(
                title: Text(s.dayName),
                subtitle: Text(
                    '${dayKey(s.startedAt)} · ${fmtDuration(s.duration)} · '
                    '${s.completedSets} ${context.tr('مجموعة', 'sets')} · '
                    '${context.tr('الحجم', 'volume')}: ${fmtWeight(s.volumeKg, imperial)}'),
                onTap: () => context.push('/summary/${s.id}'),
              ),
            ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final order = context.isAr ? [6, 7, 1, 2, 3, 4, 5] : [1, 2, 3, 4, 5, 6, 7];
    final today = DateTime.now().weekday;
    return Row(
      children: [
        for (final w in order)
          Expanded(
            child: Semantics(
              label: '${weekdayName(context, w)}: '
                  '${plan.dayFor(w) != null ? context.tr('تمرين', 'workout') : context.tr('راحة', 'rest')}',
              child: Container(
                margin: const EdgeInsets.all(2),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: w == today
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text(weekdayName(context, w, short: true),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: w == today ? FontWeight.bold : FontWeight.normal)),
                  const SizedBox(height: 4),
                  Icon(plan.dayFor(w) != null ? Icons.fitness_center : Icons.bedtime_outlined,
                      size: 18),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayCard extends ConsumerWidget {
  const _DayCard({required this.plan, required this.day});
  final Plan plan;
  final PlanDay day;

  Future<void> _edit(BuildContext context, WidgetRef ref, PlanExercise e) async {
    final sets = TextEditingController(text: '${e.sets}');
    final rmin = TextEditingController(text: '${e.repMin}');
    final rmax = TextEditingController(text: '${e.repMax}');
    final rest = TextEditingController(text: '${e.rest}');
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(e.name),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: sets,
                keyboardType: TextInputType.number,
                decoration: dec(context.tr('عدد المجموعات', 'Sets')),
                validator: (v) => numValidator(context, v, 1, 20),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: rmin,
                    keyboardType: TextInputType.number,
                    decoration: dec(context.tr('أقل تكرار', 'Min reps')),
                    validator: (v) => numValidator(context, v, 1, 100),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: rmax,
                    keyboardType: TextInputType.number,
                    decoration: dec(context.tr('أعلى تكرار', 'Max reps')),
                    validator: (v) {
                      final base = numValidator(context, v, 1, 100);
                      if (base != null) return base;
                      final lo = parseNum(rmin.text);
                      final hi = parseNum(v ?? '');
                      if (lo != null && hi != null && hi < lo) {
                        return context.tr('أقل من الحد الأدنى', 'Below minimum');
                      }
                      return null;
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              TextFormField(
                controller: rest,
                keyboardType: TextInputType.number,
                decoration: dec(context.tr('الراحة', 'Rest'), suffix: context.tr('ثانية', 'sec')),
                validator: (v) => numValidator(context, v, 10, 600),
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
    await ref.read(dbProvider).updatePlanExercise(
        e.id,
        parseNum(sets.text)!.round(),
        parseNum(rmin.text)!.round(),
        parseNum(rmax.text)!.round(),
        parseNum(rest.text)!.round());
    ref.invalidate(activePlanProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    return Card(
      child: ExpansionTile(
        title: Text('${weekdayName(context, day.weekday)} · ${day.name}'),
        subtitle: Text(context.tr('${day.exercises.length} تمارين', '${day.exercises.length} exercises')),
        children: [
          if (day.exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(context.tr('لا توجد تمارين في هذا اليوم.', 'No exercises in this day.')),
            ),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorder: (oldIndex, newIndex) async {
              var n = newIndex;
              if (n > oldIndex) n -= 1;
              final ids = day.exercises.map((e) => e.id).toList();
              final moved = ids.removeAt(oldIndex);
              ids.insert(n, moved);
              await db.reorderPlanExercises(ids);
              ref.invalidate(activePlanProvider);
            },
            children: [
              for (final e in day.exercises)
                ListTile(
                  key: ValueKey(e.id),
                  title: Text(e.name),
                  subtitle: Text('${e.sets} × ${e.repMin}-${e.repMax} · '
                      '${context.tr('راحة', 'rest')} ${e.rest}${context.tr('ث', 's')}'),
                  onTap: () => _edit(context, ref, e),
                  trailing: IconButton(
                    tooltip: context.tr('حذف التمرين', 'Remove exercise'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await db.deletePlanExercise(e.id);
                      ref.invalidate(activePlanProvider);
                    },
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: Text(context.tr('تمرين', 'Exercise')),
                onPressed: () async {
                  final id = await context.push<int>('/library?pick=1');
                  if (id == null || !context.mounted) return;
                  await db.addPlanExercise(day.id, id);
                  ref.invalidate(activePlanProvider);
                },
              ),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text(context.tr('ابدأ', 'Start')),
                onPressed: () => startWorkout(context, ref, plan, day),
              ),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(context.tr('حذف اليوم', 'Delete day')),
                onPressed: () async {
                  final ok = await confirm(
                      context,
                      context.tr('حذف اليوم؟', 'Delete day?'),
                      context.tr('هيتم حذف اليوم وتمارينه من الخطة.',
                          'The day and its exercises are removed from the plan.'),
                      ok: context.tr('حذف', 'Delete'));
                  if (!ok || !context.mounted) return;
                  await db.deleteDay(day.id);
                  ref.invalidate(activePlanProvider);
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
