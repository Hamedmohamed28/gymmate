import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/widgets.dart';

/// المدرب الذكي: غير مفعّل في هذا الإصدار (لا يوجد backend ولا مزوّد AI).
/// الشاشة بتحفظ اختيارات "سياق الـ AI" فعليًا علشان تتطبّق لما التكامل يتفعّل.
class AiCoachScreen extends ConsumerStatefulWidget {
  const AiCoachScreen({super.key});

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachState();
}

class _AiCoachState extends ConsumerState<AiCoachScreen> {
  static const _cats = <String, List<String>>{
    'profile': ['الملف والأهداف', 'Profile / goals'],
    'workout': ['سجل التمرين', 'Workout logs'],
    'nutrition': ['سجل التغذية', 'Nutrition logs'],
    'measurements': ['القياسات', 'Measurements'],
  };

  @override
  Widget build(BuildContext context) {
    final prefs = ref.read(prefsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('المدرب الذكي', 'AI Coach'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.info_outline),
                const SizedBox(width: 8),
                Text(context.tr('غير مفعّل في هذا الإصدار', 'Not enabled in this version'),
                    style: Theme.of(context).textTheme.titleMedium),
              ]),
              const SizedBox(height: 8),
              Text(context.tr(
                  'مفيش اتصال بمزوّد ذكاء اصطناعي ولا خادم. مفاتيح الـ API لازم تفضل على الخادم '
                      'وليس داخل التطبيق. مفيش بيانات بتتبعت لأي جهة.',
                  'No AI provider or backend is connected. API keys must stay server-side, '
                      'never in the app. No data is sent anywhere.')),
            ]),
          ),
        ),
        SectionHeader(context.tr('أنواع البيانات المسموح بها مستقبلًا', 'Data categories allowed in future')),
        for (final e in _cats.entries)
          SwitchListTile(
            title: Text(context.isAr ? e.value[0] : e.value[1]),
            value: prefs.getBool('ai_ctx_${e.key}') ?? false,
            onChanged: (v) async {
              await prefs.setBool('ai_ctx_${e.key}', v);
              setState(() {});
            },
          ),
        Text(
          context.tr('كلها مقفولة افتراضيًا. الاختيارات بتتحفظ محليًا فقط.',
              'All off by default. Choices are stored locally only.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]),
    );
  }
}
