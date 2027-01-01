import 'package:counter/main.dart';
import 'package:counter/src/advanced_counter_example.dart' as advanced;
import 'package:counter/src/counter_example.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/koin.dart';
import 'package:koin_flutter/koin_flutter.dart';

void main() {
  tearDown(stopKoin);

  testWidgets('each page has its own scope and shares the single', (
    tester,
  ) async {
    startKoin((app) => app.module(advanced.homeModule));
    await tester.pumpWidget(const MyApp());
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('50'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('51'), findsOneWidget);

    // A second page: a new scoped cubit, the same single.
    await tester.tap(find.text('Push'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
  });

  testWidgets('ScopeProvider shares the scope with another route', (
    tester,
  ) async {
    startKoin((app) => app.module(advanced.homeModule));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ScopeProvider'));
    await tester.pumpAndSettle();
    expect(find.byType(advanced.UseScopePage), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('the scoped cubit is closed with the page', (tester) async {
    startKoin((app) => app.module(simpleModule));
    final page = SimpleCounterPage();
    await tester.pumpWidget(MaterialApp(home: page));
    final cubit = page.scope.get<CounterCubit>();
    cubit.increment();
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    expect(cubit.isClosed, isTrue);
  });
}
