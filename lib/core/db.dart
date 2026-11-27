import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'calc.dart';
import 'models.dart';
import 'seed.dart';

typedef DbRow = Map<String, Object?>;

const _schema = <String>[
  '''CREATE TABLE profile(
    id INTEGER PRIMARY KEY CHECK(id = 1),
    display_name TEXT, age INTEGER, height_cm REAL, weight_kg REAL,
    goal TEXT NOT NULL, experience TEXT NOT NULL,
    days_per_week INTEGER NOT NULL, session_minutes INTEGER NOT NULL,
    equipment TEXT NOT NULL, diet_notes TEXT,
    kcal_target REAL, protein_target REAL, carbs_target REAL, fat_target REAL,
    created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''',
  '''CREATE TABLE exercises(
    id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT, name TEXT NOT NULL,
    primary_muscle TEXT NOT NULL, equipment TEXT NOT NULL, pattern TEXT,
    instructions TEXT, is_custom INTEGER NOT NULL DEFAULT 0,
    is_favorite INTEGER NOT NULL DEFAULT 0, source TEXT NOT NULL)''',
  '''CREATE TABLE workout_plans(
    id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
    is_active INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)''',
  '''CREATE TABLE workout_days(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_id INTEGER NOT NULL REFERENCES workout_plans(id) ON DELETE CASCADE,
    name TEXT NOT NULL, weekday INTEGER NOT NULL, order_index INTEGER NOT NULL)''',
  '''CREATE TABLE plan_exercises(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    day_id INTEGER NOT NULL REFERENCES workout_days(id) ON DELETE CASCADE,
    exercise_id INTEGER NOT NULL REFERENCES exercises(id),
    order_index INTEGER NOT NULL, target_sets INTEGER NOT NULL,
    rep_min INTEGER NOT NULL, rep_max INTEGER NOT NULL, rest_seconds INTEGER NOT NULL)''',
  '''CREATE TABLE sessions(
    id INTEGER PRIMARY KEY AUTOINCREMENT, day_id INTEGER, plan_name TEXT,
    day_name TEXT, started_at TEXT NOT NULL, finished_at TEXT,
    paused_seconds INTEGER NOT NULL DEFAULT 0, notes TEXT, status TEXT NOT NULL)''',
  '''CREATE TABLE set_logs(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id INTEGER NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    exercise_id INTEGER NOT NULL REFERENCES exercises(id),
    exercise_name TEXT NOT NULL, set_number INTEGER NOT NULL,
    weight_kg REAL NOT NULL, reps INTEGER NOT NULL, rpe REAL,
    completed INTEGER NOT NULL DEFAULT 0, logged_at TEXT NOT NULL)''',
  '''CREATE TABLE foods(
    id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
    serving_size REAL NOT NULL, serving_unit TEXT NOT NULL,
    kcal REAL NOT NULL, protein REAL NOT NULL, carbs REAL NOT NULL, fat REAL NOT NULL,
    source TEXT NOT NULL, is_custom INTEGER NOT NULL DEFAULT 0)''',
  '''CREATE TABLE food_logs(
    id INTEGER PRIMARY KEY AUTOINCREMENT, food_id INTEGER, name TEXT NOT NULL,
    amount REAL NOT NULL, unit TEXT NOT NULL,
    kcal REAL NOT NULL, protein REAL NOT NULL, carbs REAL NOT NULL, fat REAL NOT NULL,
    meal TEXT NOT NULL, logged_at TEXT NOT NULL, day TEXT NOT NULL)''',
  '''CREATE TABLE measurements(
    id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, value REAL NOT NULL,
    unit TEXT NOT NULL, day TEXT NOT NULL, note TEXT)''',
  '''CREATE TABLE water_logs(
    id INTEGER PRIMARY KEY AUTOINCREMENT, amount_ml INTEGER NOT NULL,
    day TEXT NOT NULL, logged_at TEXT NOT NULL)''',
];

List<LoggedSet> loggedOf(List<DbRow> rows) => rows
    .map((s) => LoggedSet(
        weightKg: (s['weight_kg'] as num).toDouble(),
        reps: s['reps'] as int,
        completed: (s['completed'] as int) == 1))
    .toList();

double _d(Object? v) => (v as num).toDouble();

class AppDb {
  AppDb._(this.db);
  final Database db;

  static Future<AppDb> open() async {
    final path = p.join(await getDatabasesPath(), 'gymmate.db');
    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        final b = d.batch();
        for (final s in _schema) {
          b.execute(s);
        }
        for (final e in seedExercises) {
          b.insert('exercises', {
            'code': e.code,
            'name': e.name,
            'primary_muscle': e.muscle,
            'equipment': e.equipment,
            'pattern': e.pattern,
            'instructions': e.instructions,
            'source': 'GymMate seed (original short text, needs expert review)',
          });
        }
        for (final f in seedFoods) {
          b.insert('foods', {
            'name': f.name,
            'serving_size': f.size,
            'serving_unit': f.unit,
            'kcal': f.kcal,
            'protein': f.p,
            'carbs': f.c,
            'fat': f.f,
            'source': 'seed_estimate',
          });
        }
        await b.commit(noResult: true);
      },
    );
    return AppDb._(db);
  }

  // ---------- profile ----------
  Future<DbRow?> getProfile() async {
    final r = await db.query('profile', where: 'id = 1');
    return r.isEmpty ? null : r.first;
  }

  Future<void> saveProfile(DbRow v) async {
    final now = DateTime.now().toIso8601String();
    if (await getProfile() == null) {
      await db.insert(
          'profile', {...v, 'id': 1, 'created_at': now, 'updated_at': now});
    } else {
      await db.update('profile', {...v, 'updated_at': now}, where: 'id = 1');
    }
  }

  Future<void> updateTargets(
      double? kcal, double? protein, double? carbs, double? fat) async {
    await db.update(
        'profile',
        {
          'kcal_target': kcal,
          'protein_target': protein,
          'carbs_target': carbs,
          'fat_target': fat,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = 1');
  }

  // ---------- exercises ----------
  Future<List<DbRow>> exercises(
      {String q = '', String? muscle, bool favOnly = false}) {
    final where = <String>[];
    final args = <Object?>[];
    if (q.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${q.trim()}%');
    }
    if (muscle != null) {
      where.add('primary_muscle = ?');
      args.add(muscle);
    }
    if (favOnly) where.add('is_favorite = 1');
    return db.query('exercises',
        where: where.isEmpty ? null : where.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: 'name');
  }

  Future<DbRow?> exercise(int id) async {
    final r = await db.query('exercises', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : r.first;
  }

  Future<void> setFavorite(int id, bool fav) => db.update(
      'exercises', {'is_favorite': fav ? 1 : 0},
      where: 'id = ?', whereArgs: [id]);

  Future<int> addCustomExercise(
          String name, String muscle, String equipment, String instructions) =>
      db.insert('exercises', {
        'name': name,
        'primary_muscle': muscle,
        'equipment': equipment,
        'instructions': instructions,
        'is_custom': 1,
        'source': 'user',
      });

  // ---------- plans ----------
  Future<Plan?> activePlan() async {
    final pr = await db.query('workout_plans',
        where: 'is_active = 1', limit: 1);
    if (pr.isEmpty) return null;
    final pid = pr.first['id'] as int;
    final days = await db.query('workout_days',
        where: 'plan_id = ?', whereArgs: [pid], orderBy: 'order_index');
    final out = <PlanDay>[];
    for (final d in days) {
      final did = d['id'] as int;
      final ex = await db.rawQuery(
          'SELECT pe.id, pe.exercise_id, pe.target_sets, pe.rep_min, pe.rep_max, '
          'pe.rest_seconds, e.name FROM plan_exercises pe '
          'JOIN exercises e ON e.id = pe.exercise_id '
          'WHERE pe.day_id = ? ORDER BY pe.order_index',
          [did]);
      out.add(PlanDay(
        id: did,
        name: d['name'] as String,
        weekday: d['weekday'] as int,
        exercises: ex
            .map((r) => PlanExercise(
                  id: r['id'] as int,
                  exerciseId: r['exercise_id'] as int,
                  name: r['name'] as String,
                  sets: r['target_sets'] as int,
                  repMin: r['rep_min'] as int,
                  repMax: r['rep_max'] as int,
                  rest: r['rest_seconds'] as int,
                ))
            .toList(),
      ));
    }
    return Plan(id: pid, name: pr.first['name'] as String, days: out);
  }

  /// بيستبدل أي خطة حالية (المستخدم بيأكد قبل الاستدعاء). السجل التاريخي بيفضل
  /// لأن الجلسات بتحتفظ باسم الخطة/اليوم.
  Future<int> createPlan(String name, List<TemplateDay> days) {
    return db.transaction((txn) async {
      await txn.delete('workout_plans');
      final pid = await txn.insert('workout_plans', {
        'name': name,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      var di = 0;
      for (final d in days) {
        final did = await txn.insert('workout_days', {
          'plan_id': pid,
          'name': d.name,
          'weekday': d.weekday,
          'order_index': di++,
        });
        var ei = 0;
        for (final code in d.codes) {
          final r = await txn.query('exercises',
              columns: ['id'], where: 'code = ?', whereArgs: [code], limit: 1);
          if (r.isEmpty) continue;
          await txn.insert('plan_exercises', {
            'day_id': did,
            'exercise_id': r.first['id'],
            'order_index': ei++,
            'target_sets': 3,
            'rep_min': 8,
            'rep_max': 12,
            'rest_seconds': 90,
          });
        }
      }
      return pid;
    });
  }

  Future<void> deletePlan(int id) =>
      db.delete('workout_plans', where: 'id = ?', whereArgs: [id]);

  Future<void> addDay(int planId, String name, int weekday, int order) =>
      db.insert('workout_days', {
        'plan_id': planId,
        'name': name,
        'weekday': weekday,
        'order_index': order,
      });

  Future<void> deleteDay(int id) =>
      db.delete('workout_days', where: 'id = ?', whereArgs: [id]);

  Future<void> addPlanExercise(int dayId, int exerciseId) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(MAX(order_index), -1) AS m FROM plan_exercises WHERE day_id = ?',
        [dayId]);
    final next = (r.first['m'] as int) + 1;
    await db.insert('plan_exercises', {
      'day_id': dayId,
      'exercise_id': exerciseId,
      'order_index': next,
      'target_sets': 3,
      'rep_min': 8,
      'rep_max': 12,
      'rest_seconds': 90,
    });
  }

  Future<void> updatePlanExercise(
          int id, int sets, int repMin, int repMax, int rest) =>
      db.update(
          'plan_exercises',
          {
            'target_sets': sets,
            'rep_min': repMin,
            'rep_max': repMax,
            'rest_seconds': rest,
          },
          where: 'id = ?',
          whereArgs: [id]);

  Future<void> deletePlanExercise(int id) =>
      db.delete('plan_exercises', where: 'id = ?', whereArgs: [id]);

  Future<void> reorderPlanExercises(List<int> idsInOrder) async {
    final b = db.batch();
    for (var i = 0; i < idsInOrder.length; i++) {
      b.update('plan_exercises', {'order_index': i},
          where: 'id = ?', whereArgs: [idsInOrder[i]]);
    }
    await b.commit(noResult: true);
  }

  Future<Map<int, int>> restByExercise(int dayId) async {
    final r = await db.query('plan_exercises',
        columns: ['exercise_id', 'rest_seconds'],
        where: 'day_id = ?',
        whereArgs: [dayId]);
    return {for (final e in r) e['exercise_id'] as int: e['rest_seconds'] as int};
  }

  // ---------- sessions ----------
  Future<DbRow?> unfinishedSession() async {
    final r = await db.query('sessions',
        where: "status = 'in_progress'", limit: 1);
    return r.isEmpty ? null : r.first;
  }

  Future<DbRow?> session(int id) async {
    final r = await db.query('sessions', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : r.first;
  }

  Future<List<DbRow>> setsFor(int sessionId) => db.query('set_logs',
      where: 'session_id = ?', whereArgs: [sessionId], orderBy: 'id');

  Future<DbRow?> _prev(DatabaseExecutor x, int exerciseId, int beforeSession) async {
    final r = await x.rawQuery(
        'SELECT sl.weight_kg, sl.reps FROM set_logs sl '
        'JOIN sessions s ON s.id = sl.session_id '
        'WHERE sl.exercise_id = ? AND sl.completed = 1 AND s.status = ? AND s.id <> ? '
        'ORDER BY s.started_at DESC, sl.set_number DESC LIMIT 1',
        [exerciseId, 'finished', beforeSession]);
    return r.isEmpty ? null : r.first;
  }

  Future<DbRow?> previousPerformance(int exerciseId, int beforeSession) =>
      _prev(db, exerciseId, beforeSession);

  /// جلسة واحدة نشطة بس في نفس الوقت: لو في جلسة غير مكتملة بيرجّع رقمها (استكمال).
  Future<int> startOrResume(String planName, PlanDay day) async {
    final open = await unfinishedSession();
    if (open != null) return open['id'] as int;
    return db.transaction((txn) async {
      final sid = await txn.insert('sessions', {
        'day_id': day.id,
        'plan_name': planName,
        'day_name': day.name,
        'started_at': DateTime.now().toIso8601String(),
        'status': 'in_progress',
      });
      for (final e in day.exercises) {
        final prev = await _prev(txn, e.exerciseId, sid);
        final w = prev == null ? 0.0 : _d(prev['weight_kg']);
        final reps = prev == null ? e.repMin : prev['reps'] as int;
        for (var i = 1; i <= e.sets; i++) {
          await txn.insert('set_logs', {
            'session_id': sid,
            'exercise_id': e.exerciseId,
            'exercise_name': e.name,
            'set_number': i,
            'weight_kg': w,
            'reps': reps,
            'completed': 0,
            'logged_at': DateTime.now().toIso8601String(),
          });
        }
      }
      return sid;
    });
  }

  Future<void> updateSet(int id, double weightKg, int reps, bool completed) =>
      db.update(
          'set_logs',
          {
            'weight_kg': weightKg,
            'reps': reps,
            'completed': completed ? 1 : 0,
            'logged_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [id]);

  Future<int> addSet(int sessionId, int exerciseId, String name, int number,
          double weightKg, int reps) =>
      db.insert('set_logs', {
        'session_id': sessionId,
        'exercise_id': exerciseId,
        'exercise_name': name,
        'set_number': number,
        'weight_kg': weightKg,
        'reps': reps,
        'completed': 0,
        'logged_at': DateTime.now().toIso8601String(),
      });

  Future<void> deleteSet(int id) =>
      db.delete('set_logs', where: 'id = ?', whereArgs: [id]);

  Future<void> setSessionNotes(int id, String notes) => db.update(
      'sessions', {'notes': notes},
      where: 'id = ?', whereArgs: [id]);

  /// المجموعات غير المكتملة بتتشال عند الإنهاء (المستخدم بيتنبّه قبلها).
  Future<void> finishSession(int id, String notes) async {
    await db.transaction((txn) async {
      await txn.delete('set_logs',
          where: 'session_id = ? AND completed = 0', whereArgs: [id]);
      await txn.update(
          'sessions',
          {
            'status': 'finished',
            'finished_at': DateTime.now().toIso8601String(),
            'notes': notes,
          },
          where: 'id = ?',
          whereArgs: [id]);
    });
  }

  Future<void> deleteSession(int id) =>
      db.delete('sessions', where: 'id = ?', whereArgs: [id]);

  Future<List<SessionSummary>> recentSessions({int limit = 5}) async {
    final rows = await db.query('sessions',
        where: "status = 'finished'", orderBy: 'started_at DESC', limit: limit);
    final out = <SessionSummary>[];
    for (final r in rows) {
      final id = r['id'] as int;
      final logged = loggedOf(await setsFor(id));
      final started = DateTime.parse(r['started_at'] as String);
      final fin = DateTime.parse(r['finished_at'] as String);
      out.add(SessionSummary(
        id: id,
        planName: (r['plan_name'] as String?) ?? '',
        dayName: (r['day_name'] as String?) ?? '',
        startedAt: started,
        duration:
            sessionDuration(started, fin, pausedSeconds: r['paused_seconds'] as int),
        volumeKg: totalVolume(logged),
        completedSets: logged.where((s) => s.completed).length,
      ));
    }
    return out;
  }

  Future<List<DateTime>> sessionDates() async {
    final r = await db.query('sessions',
        columns: ['started_at'], where: "status = 'finished'");
    return r.map((e) => DateTime.parse(e['started_at'] as String)).toList();
  }

  // ---------- nutrition ----------
  Future<List<DbRow>> foods({String q = ''}) => db.query('foods',
      where: q.trim().isEmpty ? null : 'name LIKE ?',
      whereArgs: q.trim().isEmpty ? null : ['%${q.trim()}%'],
      orderBy: 'is_custom DESC, name');

  Future<int> addCustomFood(String name, double size, String unit, double kcal,
          double protein, double carbs, double fat) =>
      db.insert('foods', {
        'name': name,
        'serving_size': size,
        'serving_unit': unit,
        'kcal': kcal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'source': 'user',
        'is_custom': 1,
      });

  /// بيحفظ "لقطة" قيم الماكروز وقت التسجيل (snapshot) حتى لو الصنف اتغيّر بعدين.
  Future<void> addFoodLog(
      {required String day,
      required String meal,
      required DbRow food,
      required double amount,
      required Macros macros}) {
    final isToday = day == dayKey(DateTime.now());
    final at = isToday
        ? DateTime.now()
        : DateTime.parse(day).add(const Duration(hours: 12));
    return db.insert('food_logs', {
      'food_id': food['id'],
      'name': food['name'],
      'amount': amount,
      'unit': food['serving_unit'],
      'kcal': macros.kcal,
      'protein': macros.protein,
      'carbs': macros.carbs,
      'fat': macros.fat,
      'meal': meal,
      'logged_at': at.toIso8601String(),
      'day': day,
    });
  }

  Future<List<DbRow>> foodLogs(String day) => db.query('food_logs',
      where: 'day = ?', whereArgs: [day], orderBy: 'logged_at');

  Future<void> scaleFoodLog(int id, double newAmount) async {
    final r = await db.query('food_logs', where: 'id = ?', whereArgs: [id]);
    if (r.isEmpty) return;
    final old = _d(r.first['amount']);
    if (old <= 0) return;
    final f = newAmount / old;
    await db.update(
        'food_logs',
        {
          'amount': newAmount,
          'kcal': _d(r.first['kcal']) * f,
          'protein': _d(r.first['protein']) * f,
          'carbs': _d(r.first['carbs']) * f,
          'fat': _d(r.first['fat']) * f,
        },
        where: 'id = ?',
        whereArgs: [id]);
  }

  Future<void> deleteFoodLog(int id) =>
      db.delete('food_logs', where: 'id = ?', whereArgs: [id]);

  Future<void> addWater(int ml) => db.insert('water_logs', {
        'amount_ml': ml,
        'day': dayKey(DateTime.now()),
        'logged_at': DateTime.now().toIso8601String(),
      });

  Future<int> waterTotal(String day) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(amount_ml), 0) AS t FROM water_logs WHERE day = ?',
        [day]);
    return (r.first['t'] as num).toInt();
  }

  // ---------- measurements ----------
  Future<List<DbRow>> measurements(String type) => db.query('measurements',
      where: 'type = ?', whereArgs: [type], orderBy: 'day ASC, id ASC');

  Future<void> addMeasurement(String type, double canonicalValue, String day,
          String? note) =>
      db.insert('measurements', {
        'type': type,
        'value': canonicalValue,
        'unit': canonicalUnit(type),
        'day': day,
        'note': note,
      });

  Future<void> updateMeasurement(
          int id, double canonicalValue, String day, String? note) =>
      db.update('measurements',
          {'value': canonicalValue, 'day': day, 'note': note},
          where: 'id = ?', whereArgs: [id]);

  Future<void> deleteMeasurement(int id) =>
      db.delete('measurements', where: 'id = ?', whereArgs: [id]);

  // ---------- export / wipe ----------
  Future<Map<String, Object?>> exportAll() async {
    const tables = [
      'profile', 'workout_plans', 'workout_days', 'plan_exercises',
      'sessions', 'set_logs', 'food_logs', 'measurements', 'water_logs',
    ];
    final out = <String, Object?>{
      'app': 'GymMate',
      'exported_at': DateTime.now().toIso8601String(),
    };
    for (final t in tables) {
      out[t] = await db.query(t);
    }
    out['custom_exercises'] =
        await db.query('exercises', where: 'is_custom = 1');
    out['custom_foods'] = await db.query('foods', where: 'is_custom = 1');
    return out;
  }

  /// بيمسح كل بيانات المستخدم محليًا (الكتالوج الأساسي بيفضل).
  Future<void> wipeUserData() async {
    await db.transaction((txn) async {
      for (final t in [
        'workout_plans', 'sessions', 'food_logs', 'measurements',
        'water_logs', 'profile',
      ]) {
        await txn.delete(t);
      }
      await txn.delete('exercises', where: 'is_custom = 1');
      await txn.delete('foods', where: 'is_custom = 1');
      await txn.update('exercises', {'is_favorite': 0});
    });
  }
}
