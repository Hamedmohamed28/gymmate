import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calc.dart';
import 'db.dart';
import 'models.dart';

final prefsProvider = Provider<SharedPreferences>(
    (ref) => throw UnimplementedError('prefsProvider must be overridden in main'));
final dbProvider = Provider<AppDb>(
    (ref) => throw UnimplementedError('dbProvider must be overridden in main'));

// ---- إعدادات (محفوظة في SharedPreferences) ----
ThemeMode _themeFrom(String? s) =>
    s == 'dark' ? ThemeMode.dark : (s == 'light' ? ThemeMode.light : ThemeMode.system);

final themeModeProvider = StateProvider<ThemeMode>(
    (ref) => _themeFrom(ref.read(prefsProvider).getString('theme')));
final langProvider = StateProvider<String>(
    (ref) => ref.read(prefsProvider).getString('lang') ?? 'ar');
final unitsImperialProvider = StateProvider<bool>(
    (ref) => ref.read(prefsProvider).getBool('imperial') ?? false);

final restVibrateProvider = StateProvider<bool>(
    (ref) => ref.read(prefsProvider).getBool('rest_vibrate') ?? true);

void setTheme(WidgetRef ref, ThemeMode m) {
  ref.read(themeModeProvider.notifier).state = m;
  ref.read(prefsProvider).setString('theme', m.name);
}

void setLang(WidgetRef ref, String lang) {
  ref.read(langProvider.notifier).state = lang;
  ref.read(prefsProvider).setString('lang', lang);
}

void setImperial(WidgetRef ref, bool v) {
  ref.read(unitsImperialProvider.notifier).state = v;
  ref.read(prefsProvider).setBool('imperial', v);
}

// ---- بيانات ----
final profileProvider =
    FutureProvider<DbRow?>((ref) => ref.watch(dbProvider).getProfile());
final activePlanProvider =
    FutureProvider<Plan?>((ref) => ref.watch(dbProvider).activePlan());
final unfinishedSessionProvider =
    FutureProvider<DbRow?>((ref) => ref.watch(dbProvider).unfinishedSession());
final recentSessionsProvider = FutureProvider<List<SessionSummary>>(
    (ref) => ref.watch(dbProvider).recentSessions());
final sessionDatesProvider =
    FutureProvider<List<DateTime>>((ref) => ref.watch(dbProvider).sessionDates());

final selectedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());

final foodLogsProvider = FutureProvider.family<List<DbRow>, String>(
    (ref, day) => ref.watch(dbProvider).foodLogs(day));
final waterProvider = FutureProvider.family<int, String>(
    (ref, day) => ref.watch(dbProvider).waterTotal(day));
final measurementsProvider = FutureProvider.family<List<DbRow>, String>(
    (ref, type) => ref.watch(dbProvider).measurements(type));

/// بيعمل refresh لكل البيانات بعد أي تعديل كبير.
void invalidateData(WidgetRef ref) {
  ref.invalidate(profileProvider);
  ref.invalidate(activePlanProvider);
  ref.invalidate(unfinishedSessionProvider);
  ref.invalidate(recentSessionsProvider);
  ref.invalidate(sessionDatesProvider);
  ref.invalidate(foodLogsProvider);
  ref.invalidate(waterProvider);
  ref.invalidate(measurementsProvider);
}

Macros macrosOf(DbRow r) => Macros(
    (r['kcal'] as num).toDouble(),
    (r['protein'] as num).toDouble(),
    (r['carbs'] as num).toDouble(),
    (r['fat'] as num).toDouble());
