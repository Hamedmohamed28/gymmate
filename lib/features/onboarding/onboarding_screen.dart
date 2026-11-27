import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/calc.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.edit = false});
  final bool edit;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen> {
  final _keys = List.generate(3, (_) => GlobalKey<FormState>());
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _diet = TextEditingController();
  int _step = 0;
  late bool _imperial = ref.read(unitsImperialProvider);
  String _goal = 'muscle_gain';
  String _exp = 'beginner';
  int _days = 3;
  int _minutes = 60;
  final Set<String> _equipment = {'gym'};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.edit) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _diet.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await ref.read(dbProvider).getProfile();
    if (p == null || !mounted) return;
    setState(() {
      _name.text = (p['display_name'] as String?) ?? '';
      _age.text = (p['age'] as int?)?.toString() ?? '';
      final h = (p['height_cm'] as num?)?.toDouble();
      _height.text = h == null ? '' : fmtNum(_imperial ? cmToIn(h) : h);
      final w = (p['weight_kg'] as num?)?.toDouble();
      _weight.text = w == null ? '' : fmtNum(_imperial ? kgToLb(w) : w);
      _goal = p['goal'] as String;
      _exp = p['experience'] as String;
      _days = p['days_per_week'] as int;
      _minutes = p['session_minutes'] as int;
      _equipment
        ..clear()
        ..addAll((p['equipment'] as String).split(',').where((e) => e.isNotEmpty));
      _diet.text = (p['diet_notes'] as String?) ?? '';
    });
  }

  void _setUnits(bool imp) {
    if (imp == _imperial) return;
    final h = parseNum(_height.text);
    final w = parseNum(_weight.text);
    setState(() {
      if (h != null) _height.text = fmtNum(imp ? cmToIn(h) : inToCm(h));
      if (w != null) _weight.text = fmtNum(imp ? kgToLb(w) : lbToKg(w));
      _imperial = imp;
    });
  }

  Future<void> _next() async {
    if (!(_keys[_step].currentState?.validate() ?? true)) return;
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      final h = parseNum(_height.text);
      final w = parseNum(_weight.text);
      await ref.read(dbProvider).saveProfile({
        'display_name': _name.text.trim().isEmpty ? null : _name.text.trim(),
        'age': parseNum(_age.text)?.round(),
        'height_cm': h == null ? null : (_imperial ? inToCm(h) : h),
        'weight_kg': w == null ? null : (_imperial ? lbToKg(w) : w),
        'goal': _goal,
        'experience': _exp,
        'days_per_week': _days,
        'session_minutes': _minutes,
        'equipment': _equipment.join(','),
        'diet_notes': _diet.text.trim().isEmpty ? null : _diet.text.trim(),
      });
      setImperial(ref, _imperial);
      await ref.read(prefsProvider).setBool('onboarded', true);
      ref.invalidate(profileProvider);
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        snack(context, context.tr('تعذّر الحفظ: $e', 'Could not save: $e'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = [_basics(context), _training(context), _extras(context)];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.edit
            ? context.tr('تعديل الملف الشخصي', 'Edit profile')
            : context.tr('إعداد GymMate', 'Set up GymMate')),
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_step + 1) / 3),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(context.tr('الخطوة ${_step + 1} من 3', 'Step ${_step + 1} of 3')),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(key: _keys[_step], child: steps[_step]),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                if (_step > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: Text(context.tr('السابق', 'Back'))),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _next,
                    child: Text(_step == 2
                        ? context.tr('ابدأ', 'Start')
                        : context.tr('التالي', 'Next')),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _basics(BuildContext context) {
    final lang = ref.watch(langProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('كل البيانات هنا اختيارية وبتتحفظ على جهازك فقط.',
          'Everything here is optional and stored only on your device.')),
      const SizedBox(height: 16),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'ar', label: Text('العربية')),
          ButtonSegment(value: 'en', label: Text('English')),
        ],
        selected: {lang},
        onSelectionChanged: (s) => setLang(ref, s.first),
      ),
      const SizedBox(height: 12),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('kg / cm')),
          ButtonSegment(value: true, label: Text('lb / in')),
        ],
        selected: {_imperial},
        onSelectionChanged: (s) => _setUnits(s.first),
      ),
      const SizedBox(height: 16),
      TextFormField(
          controller: _name,
          decoration: dec(context.tr('الاسم (اختياري)', 'Name (optional)'))),
      const SizedBox(height: 12),
      TextFormField(
        controller: _age,
        keyboardType: TextInputType.number,
        decoration: dec(context.tr('السن (اختياري)', 'Age (optional)')),
        validator: (v) => numValidator(context, v, 10, 100, optional: true),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _height,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: dec(context.tr('الطول (اختياري)', 'Height (optional)'),
            suffix: _imperial ? 'in' : 'cm'),
        validator: (v) => numValidator(
            context, v, _imperial ? 20 : 50, _imperial ? 102 : 260,
            optional: true),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _weight,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: dec(context.tr('الوزن (اختياري)', 'Weight (optional)'),
            suffix: _imperial ? 'lb' : 'kg'),
        validator: (v) => numValidator(
            context, v, _imperial ? 44 : 20, _imperial ? 880 : 400,
            optional: true),
      ),
    ]);
  }

  Widget _training(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('هدفك', 'Your goal'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final g in goalLabels.keys)
          ChoiceChip(
              label: Text(lbl(context, goalLabels, g)),
              selected: _goal == g,
              onSelected: (_) => setState(() => _goal = g)),
      ]),
      const SizedBox(height: 16),
      Text(context.tr('مستواك', 'Experience'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final e in experienceLabels.keys)
          ChoiceChip(
              label: Text(lbl(context, experienceLabels, e)),
              selected: _exp == e,
              onSelected: (_) => setState(() => _exp = e)),
      ]),
      const SizedBox(height: 16),
      Text(context.tr('أيام التمرين في الأسبوع', 'Training days per week'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (var d = 1; d <= 7; d++)
          ChoiceChip(
              label: Text('$d'),
              selected: _days == d,
              onSelected: (_) => setState(() => _days = d)),
      ]),
      const SizedBox(height: 16),
      Text(context.tr('مدة الحصة (دقيقة)', 'Session length (minutes)'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final m in const [30, 45, 60, 90])
          ChoiceChip(
              label: Text('$m'),
              selected: _minutes == m,
              onSelected: (_) => setState(() => _minutes = m)),
      ]),
    ]);
  }

  Widget _extras(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('المعدات المتاحة', 'Available equipment'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final e in equipmentLabels.keys)
          FilterChip(
            label: Text(lbl(context, equipmentLabels, e)),
            selected: _equipment.contains(e),
            onSelected: (v) =>
                setState(() => v ? _equipment.add(e) : _equipment.remove(e)),
          ),
      ]),
      const SizedBox(height: 16),
      TextFormField(
        controller: _diet,
        maxLines: 3,
        decoration: dec(context.tr('تفضيلات غذائية (اختياري)', 'Food preferences (optional)')),
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(context.tr(
              'GymMate أداة تنظيم وتتبّع، مش بديل عن الطبيب أو المدرب المؤهل. '
                  'مفيش مشاركة بيانات ولا ذكاء اصطناعي مفعّل في هذا الإصدار.',
              'GymMate is a tracking and organizing tool, not a substitute for a doctor '
                  'or qualified coach. No data sharing or AI is enabled in this version.')),
        ),
      ),
    ]);
  }
}
