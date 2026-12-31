// With logging off, Koin must not build log messages: describing a definition
// calls toString() on its qualifier, so counting those calls shows whether a
// message was built.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

class Counter {
  int value = 0;
}

class CountingQualifier extends Qualifier {
  // Qualifiers are immutable; the count lives in a separate object.
  final Counter describeCount = Counter();

  CountingQualifier() : super('counting');

  @override
  String toString() {
    describeCount.value++;
    return 'counting';
  }
}

void main() {
  test('no log message is built when logging is off', () {
    final qualifier = CountingQualifier();
    final app = koinApplication(
      (app) => app.module(
        module()
          ..single((s) => ComponentA(), qualifier: qualifier)
          ..factory((s) => ComponentB(ComponentA()), qualifier: qualifier)
          ..scope<Simple>((s) => s.scoped((s) => Simple())),
      ),
    );

    app.koin.get<ComponentA>(qualifier);
    app.koin.get<ComponentB>(qualifier);
    app.koin.createScope<Simple>('scope').close();
    app.close();

    expect(qualifier.describeCount.value, 0);
  });

  test('log messages are built when debug logging is on', () {
    final qualifier = CountingQualifier();
    final app = koinApplication(
      (app) =>
          app
            ..printLogger(level: Level.debug)
            ..module(
              module()..factory((s) => ComponentA(), qualifier: qualifier),
            ),
    );

    app.koin.get<ComponentA>(qualifier);

    expect(qualifier.describeCount.value, greaterThan(0));
  });
}
