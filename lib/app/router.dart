import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets.dart';
import '../features/ai_coach/ai_coach_screen.dart';
import '../features/dashboard/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/nutrition/food_screen.dart';
import '../features/nutrition/nutrition_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/workout/session_screen.dart';
import '../features/workout/workout_screen.dart';

GoRouter buildRouter(String initial) => GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (c, s) =>
              OnboardingScreen(edit: s.uri.queryParameters['edit'] == '1'),
        ),
        StatefulShellRoute.indexedStack(
          builder: (c, s, shell) => _Shell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/workout', builder: (c, s) => const WorkoutScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/nutrition', builder: (c, s) => const NutritionScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/progress', builder: (c, s) => const ProgressScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/coach', builder: (c, s) => const AiCoachScreen()),
            ]),
          ],
        ),
        GoRoute(
          path: '/library',
          builder: (c, s) =>
              LibraryScreen(pick: s.uri.queryParameters['pick'] == '1'),
        ),
        GoRoute(
          path: '/session/:id',
          builder: (c, s) =>
              SessionScreen(sessionId: int.parse(s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/summary/:id',
          builder: (c, s) =>
              SummaryScreen(sessionId: int.parse(s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/food',
          builder: (c, s) => FoodScreen(
            day: s.uri.queryParameters['day'] ?? '',
            meal: s.uri.queryParameters['meal'] ?? 'breakfast',
          ),
        ),
        GoRoute(path: '/settings', builder: (c, s) => const SettingsScreen()),
      ],
    );

class _Shell extends StatelessWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: context.tr('الرئيسية', 'Home')),
          NavigationDestination(
              icon: const Icon(Icons.fitness_center),
              label: context.tr('التمرين', 'Workout')),
          NavigationDestination(
              icon: const Icon(Icons.restaurant_outlined),
              selectedIcon: const Icon(Icons.restaurant),
              label: context.tr('التغذية', 'Nutrition')),
          NavigationDestination(
              icon: const Icon(Icons.show_chart),
              label: context.tr('التقدم', 'Progress')),
          NavigationDestination(
              icon: const Icon(Icons.smart_toy_outlined),
              selectedIcon: const Icon(Icons.smart_toy),
              label: context.tr('المدرب الذكي', 'AI Coach')),
        ],
      ),
    );
  }
}
