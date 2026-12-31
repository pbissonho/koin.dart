import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/koin.dart';
import 'package:koin_flutter/koin_flutter.dart';
import 'package:koin_test/koin_test.dart';

import 'classes.dart';
import 'keys.dart';

final scopeProviderModule =
    Module()..scope<FirstPage>((dsl) {
      dsl.scoped((scope) => Component(10));
    });

class FirstPage extends StatefulWidget {
  const FirstPage({super.key});

  @override
  _FirstPageState createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> {
  @override
  Widget build(BuildContext context) {
    final bloc = currentScope.get<Component>();
    return Scaffold(
      key: firstPageKey,
      appBar: AppBar(title: Text("Home Page")),
      body: Column(
        children: [
          Center(child: Text(bloc.id.toString())),
          TextButton(
            key: buttonKey,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return ScopeProvider(
                      scope: currentScope,
                      child: SecondPage(),
                    );
                  },
                ),
              );
            },
            child: Text("Push Second Page"),
          ),
        ],
      ),
    );
  }
}

class SecondPage extends StatelessWidget {
  const SecondPage({super.key});

  @override
  Widget build(BuildContext context) {
    final component = context.scope.get<Component>();

    return Scaffold(key: secondPageKey, body: Text(component.id.toString()));
  }
}

void main() {
  setUp(() {
    startKoin((app) {
      app.module(scopeProviderModule);
    });
  });

  koinTearDown();

  testWidgets('shoud get the scope passed to the context', (tester) async {
    await tester.pumpWidget(MaterialApp(home: FirstPage()));

    final fisrtPageFinder = find.byKey(firstPageKey);
    final secondPageFinder = find.byKey(secondPageKey);
    final buttonFinder = find.byType(TextButton);
    final textFinder = find.text('10');

    expect(fisrtPageFinder, findsOneWidget);

    await tester.tap(buttonFinder);
    await tester.pumpAndSettle();

    expect(secondPageFinder, findsOneWidget);

    expect(textFinder, findsOneWidget);
  });
  testWidgets('shoud trow a exception when the context does not have a scope', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: SecondPage()));

    expect(tester.takeException(), isInstanceOf<ScopeNotFoundException>());
  });
}
