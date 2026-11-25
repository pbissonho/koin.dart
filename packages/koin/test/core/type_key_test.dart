// Definitions and scopes must be keyed by the Type itself, not by its name:
// two classes with the same name in different libraries are different types.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';
import '../fixtures/a/service.dart' as a;
import '../fixtures/b/service.dart' as b;

void main() {
  test(
    'same-named types from different libraries are separate definitions',
    () {
      final app = koinApplication(
        (app) => app.module(
          module()
            ..single((s) => a.Service())
            ..single((s) => b.Service()),
        ),
      );

      expect(app.koin.get<a.Service>(), isA<a.Service>());
      expect(app.koin.get<b.Service>(), isA<b.Service>());
    },
  );

  test('same-named types from different libraries are separate scopes', () {
    final app = koinApplication(
      (app) => app.module(
        module()
          ..scope<a.Service>((s) => s.scoped((s) => ComponentA()))
          ..scope<b.Service>((s) {}),
      ),
    );

    final scopeA = app.koin.createScope<a.Service>('a');
    final scopeB = app.koin.createScope<b.Service>('b');

    expect(scopeA.getOrNull<ComponentA>(), isA<ComponentA>());
    expect(scopeB.getOrNull<ComponentA>(), isNull);
  });

  test('a string qualifier never matches a type qualifier', () {
    expect(StringQualifier('q:Service') == named<a.Service>(), isFalse);
    expect(named<a.Service>() == named<b.Service>(), isFalse);
    expect(named<a.Service>() == named<a.Service>(), isTrue);
  });
}
