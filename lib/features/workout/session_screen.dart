import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/calc.dart';
import '../../core/db.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

class _SetRow {
  _SetRow({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.number,
    required double weightKg,
    required int reps,
    required this.completed,
    required bool imperial,
  })  : weightC = TextEditingController(
            text: weightKg <= 0 ? '' : fmtNum(imperial ? kgToLb(weightKg) : weightKg)),
        repsC = TextEditingController(text: '$reps');

  factory _SetRow.from(DbRow r, bool imperial) => _SetRow(
        id: r['id'] as int,
        exerciseId: r['exercise_id'] as int,
        name: r['exercise_name'] as String,
        number: r['set_number'] as int,
        weightKg: (r['weight_kg'] as num).toDouble(),
        reps: r['reps'] as int,
        completed: (r['completed'] as int) == 1,
        imperial: imperial,
      );

  final int id, exerciseId;
  final String name;
  int number;
  bool completed;
  final TextEditingController weightC, repsC;
}

class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  ConsumerState<SessionScreen> createState() => _SessionState();
}

class _SessionState extends ConsumerState<SessionScreen> {
  final _now = ValueNotifier<DateTime>(DateTime.now());
  final _notes = TextEditingController();
  Timer? _tick;
  bool _loading = true;
  bool _missing = false;
  String? _error;
  String _title = '';
  DateTime _started = DateTime.now();
  final List<_SetRow> _rows = [];
  Map<int, String> _prev = {};
  Map<int, int> _rest = {};
  DateTime? _restEnd;
  int _restTotal = 0;
  late final bool _imperial = ref.read(unitsImperialProvider);

  @override
  void initState() {
    super.initState();
    _load();
    // الوقت بيتحسب من timestamps (مش من عدّاد)، فمش بيتأثر بإيقاف الـ timer في الخلفية.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _now.value = DateTime.now();
      final end = _restEnd;
      if (end != null && !DateTime.now().isBefore(end)) _restDone();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _now.dispose();
    _notes.dispose();
    for (final r in _rows) {
      r.weightC.dispose();
      r.repsC.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    try {
      final s = await db.session(widget.sessionId);
      if (s == null) {
        if (mounted) setState(() { _loading = false; _missing = true; });
        return;
      }
      final sets = await db.setsFor(widget.sessionId);
      final dayId = s['day_id'] as int?;
      final rest = dayId == null ? <int, int>{} : await db.restByExercise(dayId);
      final prev = <int, String>{};
      for (final id in sets.map((r) => r['exercise_id'] as int).toSet()) {
        final p = await db.previousPerformance(id, widget.sessionId);
        if (p != null) {
          prev[id] = '${fmtWeight((p['weight_kg'] as num).toDouble(), _imperial)} × ${p['reps']}';
        }
      }
      if (!mounted) return;
      setState(() {
        _title = (s['day_name'] as String?) ?? '';
        _started = DateTime.parse(s['started_at'] as String);
        _notes.text = (s['notes'] as String?) ?? '';
        _rows
          ..clear()
          ..addAll(sets.map((r) => _SetRow.from(r, _imperial)));
        _prev = prev;
        _rest = rest;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = '$e'; });
    }
  }

  void _save(_SetRow r) {
    final w = parseNum(r.weightC.text) ?? 0;
    final reps = (parseNum(r.repsC.text) ?? 0).round();
    ref.read(dbProvider).updateSet(r.id, _imperial ? lbToKg(w) : w, reps < 0 ? 0 : reps, r.completed);
  }

  void _startRest(int secs) {
    setState(() {
      _restTotal = secs;
      _restEnd = DateTime.now().add(Duration(seconds: secs));
    });
  }

  void _restDone() {
    if (ref.read(prefsProvider).getBool('rest_vibrate') ?? true) {
      HapticFeedback.heavyImpact();
    }
    if (mounted) setState(() => _restEnd = null);
  }

  Future<void> _addSet(int exerciseId) async {
    final same = _rows.where((r) => r.exerciseId == exerciseId).toList();
    final last = same.isEmpty ? null : same.last;
    final w = last == null ? 0.0 : (parseNum(last.weightC.text) ?? 0);
    final reps = last == null ? 8 : (parseNum(last.repsC.text) ?? 8).round();
    final name = last?.name ?? '';
    final id = await ref.read(dbProvider).addSet(widget.sessionId, exerciseId, name,
        same.length + 1, _imperial ? lbToKg(w) : w, reps);
    if (!mounted) return;
    setState(() => _rows.add(_SetRow(
        id: id, exerciseId: exerciseId, name: name, number: same.length + 1,
        weightKg: _imperial ? lbToKg(w) : w, reps: reps, completed: false, imperial: _imperial)));
  }

  Future<void> _addExercise() async {
    final exId = await context.push<int>('/library?pick=1');
    if (exId == null || !mounted) return;
    final db = ref.read(dbProvider);
    final ex = await db.exercise(exId);
    if (ex == null || !mounted) return;
    final name = ex['name'] as String;
    final id = await db.addSet(widget.sessionId, exId, name, 1, 0, 8);
    if (!mounted) return;
    setState(() => _rows.add(_SetRow(
        id: id, exerciseId: exId, name: name, number: 1,
        weightKg: 0, reps: 8, completed: false, imperial: _imperial)));
  }

  Future<void> _deleteSet(_SetRow r) async {
    await ref.read(dbProvider).deleteSet(r.id);
    if (!mounted) return;
    setState(() {
      _rows.remove(r);
      var n = 1;
      for (final x in _rows.where((x) => x.exerciseId == r.exerciseId)) {
        x.number = n++;
      }
    });
  }

  Future<void> _finish() async {
    final done = _rows.where((r) => r.completed).length;
    final pending = _rows.length - done;
    if (done == 0) {
      final discard = await confirm(
          context,
          context.tr('لا توجد مجموعات مكتملة', 'No completed sets'),
          context.tr('هل تريد حذف هذه الجلسة؟', 'Discard this session?'),
          ok: context.tr('حذف الجلسة', 'Discard'));
      if (discard && mounted) await _delete();
      return;
    }
    final ok = await confirm(
        context,
        context.tr('إنهاء الجلسة؟', 'Finish session?'),
        pending > 0
            ? context.tr('هيتم تجاهل $pending مجموعة غير مكتملة.',
                '$pending incomplete sets will be discarded.')
            : context.tr('هيتم حفظ الجلسة.', 'The session will be saved.'));
    if (!ok || !mounted) return;
    await ref.read(dbProvider).finishSession(widget.sessionId, _notes.text.trim());
    if (!mounted) return;
    invalidateData(ref);
    context.go('/summary/${widget.sessionId}');
  }

  Future<void> _delete() async {
    await ref.read(dbProvider).deleteSession(widget.sessionId);
    if (!mounted) return;
    invalidateData(ref);
    context.go('/home');
  }

  Future<void> _cancel() async {
    final ok = await confirm(
        context,
        context.tr('إلغاء الجلسة؟', 'Cancel session?'),
        context.tr('كل المجموعات المسجلة في هذه الجلسة هتتحذف.',
            'All sets logged in this session will be deleted.'),
        ok: context.tr('إلغاء الجلسة', 'Cancel session'));
    if (ok && mounted) await _delete();
  }

  Widget _header() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ValueListenableBuilder<DateTime>(
          valueListenable: _now,
          builder: (context, now, _) {
            final end = _restEnd;
            final int remaining =
                end == null ? 0 : end.difference(now).inSeconds.clamp(0, 99999).toInt();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.timer_outlined),
                const SizedBox(width: 8),
                Text('${context.tr('مدة الجلسة', 'Session')}: ${fmtDuration(now.difference(_started))}',
                    style: Theme.of(context).textTheme.titleMedium),
              ]),
              const SizedBox(height: 8),
              if (end != null) ...[
                Row(children: [
                  Text('${context.tr('راحة', 'Rest')}: ${fmtDuration(Duration(seconds: remaining))}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    tooltip: context.tr('إيقاف الراحة', 'Stop rest'),
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: () => setState(() => _restEnd = null),
                  ),
                ]),
                LinearProgressIndicator(value: _restTotal == 0 ? 0 : 1 - remaining / _restTotal),
              ] else
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text('${context.tr('راحة', 'Rest')}:'),
                  for (final s in const [30, 60, 90, 120])
                    ActionChip(label: Text('${s}s'), onPressed: () => _startRest(s)),
                  ActionChip(
                    label: Text(context.tr('مخصص', 'Custom')),
                    onPressed: () async {
                      final v = await promptNumber(context,
                          title: context.tr('مدة الراحة', 'Rest duration'),
                          label: context.tr('ثواني', 'Seconds'),
                          min: 5, max: 900);
                      if (v != null) _startRest(v.round());
                    },
                  ),
                ]),
            ]);
          },
        ),
      ),
    );
  }

  Widget _exerciseCard(int exerciseId, List<_SetRow> sets) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sets.first.name, style: Theme.of(context).textTheme.titleMedium),
          if (_prev[exerciseId] != null)
            Text('${context.tr('السابق', 'Previous')}: ${_prev[exerciseId]}',
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final r in sets)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 24, child: Text('${r.number}')),
                Expanded(
                  child: TextField(
                    controller: r.weightC,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: dec(context.tr('الوزن', 'Weight'), suffix: _imperial ? 'lb' : 'kg'),
                    onChanged: (_) => _save(r),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: r.repsC,
                    keyboardType: TextInputType.number,
                    decoration: dec(context.tr('تكرار', 'Reps')),
                    onChanged: (_) => _save(r),
                  ),
                ),
                IconButton(
                  tooltip: r.completed
                      ? context.tr('مكتملة', 'Completed')
                      : context.tr('علّم كمكتملة', 'Mark complete'),
                  icon: Icon(r.completed ? Icons.check_circle : Icons.radio_button_unchecked),
                  onPressed: () {
                    setState(() => r.completed = !r.completed);
                    _save(r);
                    if (r.completed) _startRest(_rest[r.exerciseId] ?? 90);
                  },
                ),
                IconButton(
                  tooltip: context.tr('حذف المجموعة', 'Delete set'),
                  icon: const Icon(Icons.close),
                  onPressed: () => _deleteSet(r),
                ),
              ]),
            ),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: Text(context.tr('إضافة مجموعة', 'Add set')),
            onPressed: () => _addSet(exerciseId),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _missing) {
      return Scaffold(
        appBar: AppBar(),
        body: _error != null
            ? ErrorState(message: _error!, onRetry: () {
                setState(() { _loading = true; _error = null; });
                _load();
              })
            : EmptyState(
                icon: Icons.search_off,
                title: context.tr('الجلسة غير موجودة', 'Session not found'),
                action: FilledButton(
                    onPressed: () => context.go('/home'),
                    child: Text(context.tr('الرئيسية', 'Home')))),
      );
    }
    final groups = <int, List<_SetRow>>{};
    for (final r in _rows) {
      groups.putIfAbsent(r.exerciseId, () => []).add(r);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'cancel') _cancel();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'cancel', child: Text(context.tr('إلغاء الجلسة', 'Cancel session'))),
            ],
          ),
        ],
      ),
      body: Column(children: [
        _header(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final e in groups.entries) _exerciseCard(e.key, e.value),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(context.tr('إضافة تمرين', 'Add exercise')),
                  onPressed: _addExercise,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: TextField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: dec(context.tr('ملاحظات', 'Notes')),
                  onChanged: (v) => ref.read(dbProvider).setSessionNotes(widget.sessionId, v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: FilledButton.icon(
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(context.tr('إنهاء الجلسة', 'Finish session')),
                  onPressed: _finish,
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

// ---------------- ملخص الجلسة ----------------
class _SummaryData {
  _SummaryData(this.session, this.sets);
  final DbRow session;
  final List<DbRow> sets;
}

final _summaryProvider = FutureProvider.family<_SummaryData?, int>((ref, id) async {
  final db = ref.watch(dbProvider);
  final s = await db.session(id);
  if (s == null) return null;
  return _SummaryData(s, await db.setsFor(id));
});

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_summaryProvider(sessionId));
    final imperial = ref.watch(unitsImperialProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ملخص الجلسة', 'Session summary'))),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: '$e', onRetry: () => ref.invalidate(_summaryProvider(sessionId))),
        data: (d) {
          if (d == null) {
            return EmptyState(
                icon: Icons.search_off,
                title: context.tr('الجلسة غير موجودة', 'Session not found'));
          }
          final started = DateTime.parse(d.session['started_at'] as String);
          final finStr = d.session['finished_at'] as String?;
          final dur = finStr == null
              ? Duration.zero
              : sessionDuration(started, DateTime.parse(finStr),
                  pausedSeconds: d.session['paused_seconds'] as int);
          final logged = loggedOf(d.sets);
          final byEx = <String, List<DbRow>>{};
          for (final s in d.sets.where((s) => (s['completed'] as int) == 1)) {
            byEx.putIfAbsent(s['exercise_name'] as String, () => []).add(s);
          }
          final notes = (d.session['notes'] as String?) ?? '';
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('${d.session['day_name'] ?? ''}', style: Theme.of(context).textTheme.titleLarge),
            Text(dayKey(started)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: MetricCard(label: context.tr('المدة', 'Duration'), value: fmtDuration(dur))),
              Expanded(
                  child: MetricCard(
                      label: context.tr('المجموعات', 'Sets'),
                      value: '${logged.where((s) => s.completed).length}')),
              Expanded(
                  child: MetricCard(
                      label: context.tr('الحجم', 'Volume'),
                      value: fmtWeight(totalVolume(logged), imperial))),
            ]),
            Text(
              context.tr(
                  'الحجم = مجموع (الوزن × التكرارات) للمجموعات المكتملة بوزن أكبر من صفر. مقياس واحد فقط للتقدم.',
                  'Volume = sum of (weight × reps) for completed sets with weight > 0. One measure of progress only.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SectionHeader(context.tr('التمارين', 'Exercises')),
            for (final e in byEx.entries)
              Card(
                child: ListTile(
                  title: Text(e.key),
                  subtitle: Text(e.value
                      .map((s) =>
                          '${fmtWeight((s['weight_kg'] as num).toDouble(), imperial)} × ${s['reps']}')
                      .join('   ')),
                ),
              ),
            if (notes.isNotEmpty) ...[
              SectionHeader(context.tr('ملاحظات', 'Notes')),
              Text(notes),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/home'),
              child: Text(context.tr('تم', 'Done')),
            ),
          ]);
        },
      ),
    );
  }
}
