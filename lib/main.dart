import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'core/db.dart';
import 'core/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class _Ready {
  _Ready(this.db, this.prefs, this.router);
  final AppDb db;
  final SharedPreferences prefs;
  final GoRouter router;
}

/// شاشة البداية: بتجهّز قاعدة البيانات المحلية، وبتعرض خطأ واضح مع إعادة محاولة
/// بدل شاشة فاضية. مبتعتمدش على الشبكة.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<_Ready> _future = _init();

  Future<_Ready> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDb.open();
    final profile = await db.getProfile();
    return _Ready(db, prefs, buildRouter(profile == null ? '/onboarding' : '/home'));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Ready>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasData) {
          final r = snap.data!;
          return ProviderScope(
            overrides: [
              dbProvider.overrideWithValue(r.db),
              prefsProvider.overrideWithValue(r.prefs),
            ],
            child: GymMateApp(router: r.router),
          );
        }
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: snap.hasError
                    ? Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: 12),
                        const Text('تعذّر بدء التطبيق / Could not start the app'),
                        const SizedBox(height: 8),
                        Text('${snap.error}', textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => _future = _init()),
                          child: const Text('إعادة المحاولة / Retry'),
                        ),
                      ])
                    : const Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.fitness_center, size: 64),
                        SizedBox(height: 12),
                        Text('GymMate', style: TextStyle(fontSize: 28)),
                        SizedBox(height: 24),
                        CircularProgressIndicator(),
                      ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
