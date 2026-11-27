import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

/// pick=true: الشاشة بترجّع id التمرين اللي اتضغط عليه (بتتستخدم لإضافة تمرين لخطة/جلسة).
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.pick = false});
  final bool pick;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<LibraryScreen> {
  final _q = TextEditingController();
  String? _muscle;
  bool _favOnly = false;
  List<DbRow>? _items;
  String? _error;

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
      final r = await ref
          .read(dbProvider)
          .exercises(q: _q.text, muscle: _muscle, favOnly: _favOnly);
      if (mounted) setState(() { _items = r; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _addCustom() async {
    final name = TextEditingController();
    final instr = TextEditingController();
    var muscle = muscleLabels.keys.first;
    var equip = 'bodyweight';
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text(context.tr('تمرين جديد', 'New exercise')),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                  controller: name,
                  decoration: dec(context.tr('الاسم', 'Name')),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? context.tr('مطلوب', 'Required')
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: muscle,
                  decoration: dec(context.tr('العضلة الرئيسية', 'Main muscle')),
                  items: [
                    for (final m in muscleLabels.keys)
                      DropdownMenuItem(value: m, child: Text(lbl(context, muscleLabels, m)))
                  ],
                  onChanged: (v) => set(() => muscle = v ?? muscle),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: equip,
                  decoration: dec(context.tr('المعدات', 'Equipment')),
                  items: [
                    for (final m in equipmentLabels.keys.where((k) => k != 'gym'))
                      DropdownMenuItem(value: m, child: Text(lbl(context, equipmentLabels, m)))
                  ],
                  onChanged: (v) => set(() => equip = v ?? equip),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: instr,
                  maxLines: 3,
                  decoration: dec(context.tr('ملاحظات / طريقة الأداء (اختياري)', 'Notes / instructions (optional)')),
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
                if (formKey.currentState!.validate()) Navigator.pop(d, true);
              },
              child: Text(context.tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(dbProvider).addCustomExercise(
        name.text.trim(), muscle, equip, instr.text.trim());
    await _load();
  }

  Future<void> _addToPlan(DbRow ex) async {
    final plan = ref.read(activePlanProvider).valueOrNull;
    if (plan == null || plan.days.isEmpty) {
      snack(context, context.tr('أنشئ خطة وأضف يومًا أولًا من شاشة التمرين.',
          'Create a plan with at least one day first (Workout tab).'));
      return;
    }
    final day = await showDialog<int>(
      context: context,
      builder: (d) => SimpleDialog(
        title: Text(context.tr('أضف إلى أي يوم؟', 'Add to which day?')),
        children: [
          for (final pd in plan.days)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(d, pd.id),
              child: Text('${weekdayName(context, pd.weekday)} · ${pd.name}'),
            ),
        ],
      ),
    );
    if (day == null || !mounted) return;
    await ref.read(dbProvider).addPlanExercise(day, ex['id'] as int);
    ref.invalidate(activePlanProvider);
    if (mounted) snack(context, context.tr('تمت الإضافة للخطة', 'Added to plan'));
  }

  void _detail(DbRow ex) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ex['name'] as String, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('${lbl(context, muscleLabels, ex['primary_muscle'] as String)} · '
                  '${lbl(context, equipmentLabels, ex['equipment'] as String)}'),
              const SizedBox(height: 12),
              Text(((ex['instructions'] as String?) ?? '').isEmpty
                  ? context.tr('لا توجد تعليمات مسجّلة.', 'No instructions recorded.')
                  : ex['instructions'] as String),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.image_not_supported_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(context.tr('لا توجد وسائط (صور/فيديو) في هذا الإصدار.',
                        'No media (images/video) in this version.'))),
              ]),
              const SizedBox(height: 8),
              Text(
                context.tr('المصدر: ${ex['source']}. للإرشاد العام فقط، استشر مدربًا مؤهلًا عند الحاجة.',
                    'Source: ${ex['source']}. General guidance only; consult a qualified coach if needed.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.playlist_add),
                  label: Text(context.tr('أضف للخطة', 'Add to plan')),
                  onPressed: () {
                    Navigator.pop(sheet);
                    _addToPlan(ex);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.pick
              ? context.tr('اختر تمرين', 'Pick an exercise')
              : context.tr('مكتبة التمارين', 'Exercise library'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustom,
        icon: const Icon(Icons.add),
        label: Text(context.tr('تمرين مخصص', 'Custom exercise')),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            controller: _q,
            decoration: dec(context.tr('ابحث بالاسم', 'Search by name'))
                .copyWith(prefixIcon: const Icon(Icons.search)),
            onChanged: (_) => _load(),
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: FilterChip(
                  avatar: const Icon(Icons.star, size: 16),
                  label: Text(context.tr('المفضلة', 'Favorites')),
                  selected: _favOnly,
                  onSelected: (v) {
                    setState(() => _favOnly = v);
                    _load();
                  },
                ),
              ),
              for (final m in muscleLabels.keys)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: ChoiceChip(
                    label: Text(lbl(context, muscleLabels, m)),
                    selected: _muscle == m,
                    onSelected: (v) {
                      setState(() => _muscle = v ? m : null);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : items == null
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off,
                          title: context.tr('مفيش نتائج', 'No results'))
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (c, i) {
                            final ex = items[i];
                            final fav = (ex['is_favorite'] as int) == 1;
                            return ListTile(
                              title: Text(ex['name'] as String),
                              subtitle: Text(
                                  '${lbl(context, muscleLabels, ex['primary_muscle'] as String)} · '
                                  '${lbl(context, equipmentLabels, ex['equipment'] as String)}'
                                  '${(ex['is_custom'] as int) == 1 ? ' · ${context.tr('مخصص', 'custom')}' : ''}'),
                              leading: const CircleAvatar(child: Icon(Icons.fitness_center)),
                              trailing: IconButton(
                                tooltip: context.tr('مفضلة', 'Favorite'),
                                icon: Icon(fav ? Icons.star : Icons.star_border),
                                onPressed: () async {
                                  await ref
                                      .read(dbProvider)
                                      .setFavorite(ex['id'] as int, !fav);
                                  _load();
                                },
                              ),
                              onTap: () => widget.pick
                                  ? context.pop(ex['id'] as int)
                                  : _detail(ex),
                            );
                          },
                        ),
        ),
      ]),
    );
  }
}
