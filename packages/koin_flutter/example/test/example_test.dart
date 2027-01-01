import 'package:example/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/koin.dart';

void main() {
  tearDown(stopKoin);

  testWidgets('Basic Counter opens', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Basic Counter'));
    await tester.pumpAndSettle();
    expect(find.text('Counter page'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('Scope Provider shares the scope', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Scope Provider'));
    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);
    await tester.tap(find.text('Push Second Page'));
    await tester.pumpAndSettle();
    expect(find.text('Second Page'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });
}
