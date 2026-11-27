import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final lang = ref.watch(langProvider);
    final imperial = ref.watch(unitsImperialProvider);
    final prefs = ref.read(prefsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('الإعدادات', 'Settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(context.tr('تعديل الملف الشخصي', 'Edit profile')),
          onTap: () => context.push('/onboarding?edit=1'),
        ),
        SectionHeader(context.tr('المظهر', 'Appearance')),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(context.tr('النظام', 'System'))),
            ButtonSegment(value: ThemeMode.light, label: Text(context.tr('فاتح', 'Light'))),
            ButtonSegment(value: ThemeMode.dark, label: Text(context.tr('داكن', 'Dark'))),
          ],
          selected: {mode},
          onSelectionChanged: (s) => setTheme(ref, s.first),
        ),
        SectionHeader(context.tr('اللغة', 'Language')),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'ar', label: Text('العربية')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {lang},
          onSelectionChanged: (s) => setLang(ref, s.first),
        ),
        SectionHeader(context.tr('الوحدات', 'Units')),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('kg / cm')),
            ButtonSegment(value: true, label: Text('lb / in')),
          ],
          selected: {imperial},
          onSelectionChanged: (s) => setImperial(ref, s.first),
        ),
        SwitchListTile(
          title: Text(context.tr('اهتزاز عند انتهاء الراحة', 'Vibrate when rest ends')),
          value: ref.watch(restVibrateProvider),
          onChanged: (v) {
            ref.read(restVibrateProvider.notifier).state = v;
            prefs.setBool('rest_vibrate', v);
          },
        ),
        SectionHeader(context.tr('الخصوصية والبيانات', 'Privacy & data')),
        ListTile(
          leading: const Icon(Icons.copy_all_outlined),
          title: Text(context.tr('تصدير بياناتي (JSON)', 'Export my data (JSON)')),
          subtitle: Text(context.tr('بينسخ البيانات للحافظة عند الضغط فقط.', 'Copies data to the clipboard only when you tap.')),
          onTap: () async {
            final data = await ref.read(dbProvider).exportAll();
            await Clipboard.setData(
                ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
            if (context.mounted) {
              snack(context, context.tr('تم نسخ البيانات للحافظة', 'Data copied to clipboard'));
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever_outlined),
          title: Text(context.tr('حذف كل بياناتي من الجهاز', 'Delete all my data from this device')),
          onTap: () async {
            final ok = await confirm(
                context,
                context.tr('حذف كل البيانات؟', 'Delete all data?'),
                context.tr('هيتم مسح الملف الشخصي والخطط والجلسات والأكل والقياسات نهائيًا من الجهاز. لا يمكن التراجع.',
                    'Profile, plans, sessions, meals and measurements will be permanently erased from this device. This cannot be undone.'),
                ok: context.tr('حذف نهائي', 'Delete permanently'));
            if (!ok || !context.mounted) return;
            await ref.read(dbProvider).wipeUserData();
            await prefs.remove('onboarded');
            invalidateData(ref);
            if (context.mounted) context.go('/onboarding');
          },
        ),
        SectionHeader(context.tr('عن التطبيق', 'About')),
        ListTile(
          title: const Text('GymMate 0.1.0'),
          subtitle: Text(context.tr(
              'أداة تنظيم وتتبّع. مش بديل عن الطبيب أو المدرب المؤهل. كل البيانات محلية على جهازك.',
              'A tracking tool, not a substitute for a doctor or qualified coach. All data stays on your device.')),
        ),
      ]),
    );
  }
}
