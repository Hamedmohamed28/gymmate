/// بيانات أولية (seed). كل النصوص هنا مكتوبة أصليًا ومختصرة ومحتاجة مراجعة مختص.
/// قيم الأكل تقريبية (تقديرية) وبتظهر في التطبيق بعلامة "تقديري" — مش بيانات مُتحقَّق منها.

class SeedExercise {
  const SeedExercise(this.code, this.name, this.muscle, this.equipment,
      this.pattern, this.instructions);
  final String code, name, muscle, equipment, pattern, instructions;
}

const seedExercises = <SeedExercise>[
  SeedExercise('bench', 'ضغط البنش بالبار (Barbell Bench Press)', 'chest',
      'barbell', 'push', 'ثبّت كتفيك على البنش، انزل بالبار ببطء لمنتصف الصدر، ثم ادفع لأعلى بتحكم.'),
  SeedExercise('dbpress', 'ضغط دمبل على البنش (Dumbbell Bench Press)', 'chest',
      'dumbbell', 'push', 'انزل بالدمبلز بجانب الصدر بتحكم ثم ادفعهم لأعلى حتى يقتربوا من بعض دون ارتطام.'),
  SeedExercise('pushup', 'تمرين الضغط (Push-up)', 'chest', 'bodyweight', 'push',
      'جسمك في خط مستقيم، انزل بالصدر نحو الأرض ثم ادفع لأعلى. اجعل الركبتين على الأرض لتخفيف الصعوبة.'),
  SeedExercise('ohp', 'ضغط الأكتاف بالبار (Overhead Press)', 'shoulders',
      'barbell', 'push', 'من وضع الوقوف، ادفع البار فوق الرأس مع شد البطن وعدم تقوّس أسفل الظهر.'),
  SeedExercise('latraise', 'رفرفة جانبية (Lateral Raise)', 'shoulders',
      'dumbbell', 'isolation', 'ارفع الدمبلز للجانبين حتى مستوى الكتف بوزن خفيف وحركة بطيئة.'),
  SeedExercise('row', 'تجديف بالبار (Barbell Row)', 'back', 'barbell', 'pull',
      'ميّل جذعك للأمام بظهر مستقيم واسحب البار نحو أسفل الصدر مع ضم لوحي الكتف.'),
  SeedExercise('latpd', 'سحب أمامي (Lat Pulldown)', 'back', 'cable', 'pull',
      'اسحب البار نحو أعلى الصدر بقيادة المرفقين، ثم أرجعه ببطء دون تأرجح الجسم.'),
  SeedExercise('pullup', 'عقلة (Pull-up)', 'back', 'bodyweight', 'pull',
      'تعلّق بالبار واسحب جسمك لأعلى حتى يقترب الذقن من البار، ثم انزل بتحكم.'),
  SeedExercise('curl', 'ثني الباي بالدمبل (Dumbbell Curl)', 'biceps',
      'dumbbell', 'isolation', 'ثبّت المرفقين بجانب الجسم وارفع الدمبل بتحكم دون تأرجح.'),
  SeedExercise('tricep', 'سحب التراي بالكابل (Triceps Pushdown)', 'triceps',
      'cable', 'isolation', 'ثبّت المرفقين بجانب الجسم وافرد الذراعين للأسفل ثم ارجع ببطء.'),
  SeedExercise('squat', 'سكوات بالبار (Barbell Squat)', 'quads', 'barbell',
      'squat', 'انزل بالورك والركبتين معًا مع ظهر ثابت وقدمين ثابتتين، ثم ارتفع بدفع القدمين للأرض.'),
  SeedExercise('legpress', 'ضغط الأرجل (Leg Press)', 'quads', 'machine',
      'squat', 'ادفع المنصة بالقدمين دون قفل الركبتين بالكامل، وارجع ببطء مع بقاء الظهر ملاصقًا للمقعد.'),
  SeedExercise('rdl', 'رفعة رومانية (Romanian Deadlift)', 'hamstrings',
      'barbell', 'hinge', 'ادفع الورك للخلف مع ركبتين مثنيتين قليلًا وظهر مستقيم، ثم ارجع للوقوف.'),
  SeedExercise('lunge', 'لانجز (Walking Lunge)', 'quads', 'dumbbell', 'lunge',
      'اخطُ خطوة واسعة وانزل بالركبة الخلفية نحو الأرض ثم ادفع للأمام للخطوة التالية.'),
  SeedExercise('calf', 'رفع السمانة (Calf Raise)', 'calves', 'machine',
      'isolation', 'ارفع كعبيك لأقصى مدى ثم انزل ببطء لشد كامل.'),
  SeedExercise('plank', 'بلانك (Plank)', 'core', 'bodyweight', 'core',
      'استند على الساعدين وجسمك في خط مستقيم مع شد البطن، وتنفّس بانتظام.'),
  SeedExercise('hipthrust', 'هيب ثراست (Hip Thrust)', 'glutes', 'barbell',
      'hinge', 'ظهرك العلوي على بنش، ادفع الورك لأعلى حتى يصير الجسم في خط مستقيم ثم انزل بتحكم.'),
  SeedExercise('legcurl', 'ثني الأرجل (Leg Curl)', 'hamstrings', 'machine',
      'isolation', 'اثنِ الركبتين لسحب الوزن نحو الخلف ثم ارجع ببطء.'),
];

class SeedFood {
  const SeedFood(this.name, this.size, this.unit, this.kcal, this.p, this.c, this.f);
  final String name, unit;
  final double size, kcal, p, c, f;
}

/// قيم تقريبية عامة (تقديرية) لكل حجم حصة مذكور.
const seedFoods = <SeedFood>[
  SeedFood('صدر دجاج مشوي', 100, 'g', 165, 31, 0, 3.6),
  SeedFood('أرز أبيض مطبوخ', 100, 'g', 130, 2.7, 28, 0.3),
  SeedFood('بيضة مسلوقة (حبة)', 50, 'g', 78, 6.3, 0.6, 5.3),
  SeedFood('فول مدمس', 100, 'g', 110, 7.6, 20, 0.4),
  SeedFood('عيش بلدي', 100, 'g', 250, 9, 49, 3),
  SeedFood('شوفان (جاف)', 100, 'g', 389, 16.9, 66.3, 6.9),
  SeedFood('زبادي', 100, 'g', 61, 3.5, 4.7, 3.3),
  SeedFood('موز', 100, 'g', 89, 1.1, 22.8, 0.3),
  SeedFood('لحم بقري مشوي', 100, 'g', 250, 26, 0, 15),
  SeedFood('سمك بلطي مشوي', 100, 'g', 128, 26, 0, 2.7),
  SeedFood('عدس مطبوخ', 100, 'g', 116, 9, 20, 0.4),
  SeedFood('مكرونة مطبوخة', 100, 'g', 158, 5.8, 31, 0.9),
  SeedFood('بطاطس مسلوقة', 100, 'g', 87, 1.9, 20, 0.1),
  SeedFood('زيت زيتون', 10, 'g', 88, 0, 0, 10),
  SeedFood('لبن كامل الدسم', 100, 'ml', 61, 3.2, 4.8, 3.3),
  SeedFood('تونة معلبة (في ماء)', 100, 'g', 116, 26, 0, 1),
];

// ---- قوالب الخطط (اقتراحات قابلة للتعديل) ----
class TemplateDay {
  const TemplateDay(this.name, this.weekday, this.codes);
  final String name;
  final int weekday; // 1=Mon..7=Sun
  final List<String> codes;
}

class PlanTemplate {
  const PlanTemplate(this.ar, this.en, this.days);
  final String ar, en;
  final List<TemplateDay> days;
}

const planTemplates = <PlanTemplate>[
  PlanTemplate('جسم كامل (3 أيام)', 'Full Body (3 days)', [
    TemplateDay('جسم كامل A', 1, ['squat', 'bench', 'row', 'plank']),
    TemplateDay('جسم كامل B', 3, ['rdl', 'ohp', 'latpd', 'curl', 'calf']),
    TemplateDay('جسم كامل C', 5, ['legpress', 'dbpress', 'pullup', 'tricep', 'plank']),
  ]),
  PlanTemplate('علوي / سفلي (4 أيام)', 'Upper / Lower (4 days)', [
    TemplateDay('علوي A', 1, ['bench', 'row', 'ohp', 'latpd', 'curl', 'tricep']),
    TemplateDay('سفلي A', 2, ['squat', 'rdl', 'legcurl', 'calf']),
    TemplateDay('علوي B', 4, ['dbpress', 'pullup', 'latraise', 'curl', 'tricep']),
    TemplateDay('سفلي B', 5, ['legpress', 'hipthrust', 'lunge', 'plank']),
  ]),
  PlanTemplate('دفع / سحب / أرجل', 'Push / Pull / Legs', [
    TemplateDay('دفع (Push)', 1, ['bench', 'ohp', 'latraise', 'tricep']),
    TemplateDay('سحب (Pull)', 3, ['row', 'latpd', 'pullup', 'curl']),
    TemplateDay('أرجل (Legs)', 5, ['squat', 'rdl', 'legpress', 'calf']),
  ]),
  PlanTemplate('خطة فارغة (مخصصة)', 'Blank (custom)', []),
];
