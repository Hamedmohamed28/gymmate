import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmate/core/widgets.dart';

void main() {
  testWidgets('EmptyState renders in RTL', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: EmptyState(
            icon: Icons.add,
            title: 'لا توجد بيانات',
            message: 'ابدأ',
            action: FilledButton(onPressed: () {}, child: const Text('إضافة')),
          ),
        ),
      ),
    ));
    expect(find.text('لا توجد بيانات'), findsOneWidget);
    expect(find.text('إضافة'), findsOneWidget);
  });
}
