// Koin exceptions must be reachable from the public library so that users can
// catch them, and creation errors must keep their original cause and stack.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

class Boom {
  Boom() {
    throw StateError('boom');
  }
}

void main() {
  test('NoBeanDefFoundException is exported by package:koin/koin.dart', () {
    final app = koinApplication((app) => app.module(module()));

    expect(
      () => app.koin.get<ComponentA>(),
      throwsA(isA<NoBeanDefFoundException>()),
    );
  });

  test('InstanceCreationException keeps the original error as cause', () {
    final app = koinApplication(
      (app) => app.module(module()..single((s) => Boom())),
    );

    expect(
      () => app.koin.get<Boom>(),
      throwsA(
        isA<InstanceCreationException>().having(
          (e) => e.cause,
          'cause',
          isA<StateError>(),
        ),
      ),
    );
  });

  test('InstanceCreationException keeps the original stack trace', () {
    final app = koinApplication(
      (app) => app.module(module()..single((s) => Boom())),
    );

    StackTrace? stackTrace;
    try {
      app.koin.get<Boom>();
    } on InstanceCreationException catch (_, st) {
      stackTrace = st;
    }

    expect(stackTrace.toString(), contains('new Boom'));
  });
}
