import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/koin.dart';
import 'package:koin_devtools/koin_devtools.dart';
import 'package:koin_flutter/koin_flutter.dart';

class Service {
  @override
  String toString() => 'service state';
}

class ScopedService {}

class ScopedPage extends StatefulWidget {
  const ScopedPage({super.key});

  @override
  State<ScopedPage> createState() => _ScopedPageState();
}

class _ScopedPageState extends State<ScopedPage> with ScopeStateMixin {
  @override
  Widget build(BuildContext context) {
    currentScope.get<ScopedService>();
    return Scaffold(
      body: TextButton(
        onPressed: () => showDevTools(context),
        child: const Text('open'),
      ),
    );
  }
}

void main() {
  setUp(() {
    startKoin((app) {
      app.module(
        Module()
          ..single((s) => Service(), qualifier: named<Service>('main'))
          ..scopeOne<ScopedService, ScopedPage>((s) => ScopedService()),
      );
    });
  });
  tearDown(stopKoin);

  testWidgets('shows the instances of the root scope', (tester) async {
    await tester.pumpWidget(const KoinDevTools());
    expect(find.text('Koin DevTools'), findsOneWidget);

    await tester.tap(find.textContaining('Id:'));
    await tester.pumpAndSettle();
    expect(find.text('Service'), findsOneWidget);

    await tester.tap(find.text('Service'));
    await tester.pumpAndSettle();
    expect(find.text('State: service state'), findsOneWidget);
    expect(find.byType(SimpleDialog), findsOneWidget);
  });

  testWidgets('showDevTools lists the scopes of the widgets', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ScopedPage()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Id:'), findsNWidgets(2));
    expect(find.textContaining('ScopedPage  Id:'), findsOneWidget);
  });
}
