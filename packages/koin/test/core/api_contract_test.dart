// Regression tests for API members that did not do what their signature or
// documentation promised. Each group names the contract being protected.
import 'dart:async';

import 'package:koin/internals.dart';
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

List<String> capturePrints(void Function() body) {
  final lines = <String>[];
  runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => lines.add(line),
    ),
  );
  return lines;
}

class Boom {
  Boom() {
    throw StateError('boom');
  }
}

class RecordingScopeObserver implements ScopeObserver {
  final events = <String>[];

  @override
  void onCreate(Scope scope) => events.add('create ${scope.id}');

  @override
  void onClose(Scope scope) => events.add('close ${scope.id}');
}

void main() {
  group('Logger', () {
    test('printLogger() installs a logger that prints', () {
      final app = koinApplication((app) => app.printLogger(level: Level.info));

      final lines = capturePrints(() => app.koin.logger.info('hello'));

      expect(lines, [contains('hello')]);
    });

    test('a level enables itself and every more severe level', () {
      final logger = Logger.print(Level.info);

      expect(logger.isAt(Level.debug), isFalse);
      expect(logger.isAt(Level.info), isTrue);
      expect(logger.isAt(Level.error), isTrue);
    });

    test('messages below the logger level are not printed', () {
      final logger = Logger.print(Level.error);

      final lines = capturePrints(() {
        logger.debug('debug');
        logger.info('info');
        logger.error('error');
      });

      expect(lines, [contains('error')]);
    });

    test('Level.none prints nothing', () {
      final logger = Logger.print(Level.none);

      final lines = capturePrints(() {
        logger.debug('debug');
        logger.info('info');
        logger.error('error');
      });

      expect(lines, isEmpty);
      expect(logger.isAt(Level.error), isFalse);
    });
  });

  group('qualifier is honoured', () {
    Module qualifiedModule() =>
        module()
          ..factoryWithParam<MyStringFactory, String>(
            (s, p) => MyStringFactory('A:$p'),
            qualifier: named('A'),
          )
          ..factoryWithParam<MyStringFactory, String>(
            (s, p) => MyStringFactory('B:$p'),
            qualifier: named('B'),
          )
          ..single(
            (s) => Component1(),
            qualifier: named('A'),
          ).bind<ComponentInterface1>()
          ..single(
            (s) => Component1(),
            qualifier: named('B'),
          ).bind<ComponentInterface1>();

    tearDown(stopKoin);

    test('KoinComponent.getWithParam', () {
      startKoin((app) => app.module(qualifiedModule()));

      final value = KoinComponent().getWithParam<MyStringFactory, String>(
        'x',
        qualifier: named('B'),
      );

      expect(value.s, 'B:x');
    });

    test('KoinComponent.bind', () {
      final koin = startKoin((app) => app.module(qualifiedModule())).koin;

      final bound = KoinComponent().bind<ComponentInterface1, Component1>(
        named('B'),
      );

      expect(bound, same(koin.get<Component1>(named('B'))));
    });

    test('Koin.bind', () {
      final koin = startKoin((app) => app.module(qualifiedModule())).koin;

      final bound = koin.bind<ComponentInterface1, Component1>(named('B'));

      expect(bound, same(koin.get<Component1>(named('B'))));
    });
  });

  group('resolution through a linked scope', () {
    test('creates a factory instance only once per get', () {
      var calls = 0;
      final app = koinApplication(
        (app) => app.module(
          module()
            ..factory((s) {
              calls++;
              return ComponentA();
            })
            ..scope<Simple>((s) {}),
        ),
      );
      final scope = app.koin.createScope<Simple>('scope');

      scope.get<ComponentA>();

      expect(calls, 1);
    });

    test('reports a creation error instead of a missing definition', () {
      final app = koinApplication(
        (app) => app.module(
          module()
            ..single((s) => Boom())
            ..scope<Simple>((s) {}),
        ),
      );
      final scope = app.koin.createScope<Simple>('scope');

      expect(
        () => scope.get<Boom>(),
        throwsA(isA<InstanceCreationException>()),
      );
    });
  });

  group('getOrNull', () {
    test('returns null when there is no definition', () {
      final app = koinApplication((app) => app.module(module()));

      expect(app.koin.getOrNull<ComponentA>(), isNull);
    });

    test('does not hide errors thrown while creating the instance', () {
      final app = koinApplication(
        (app) => app.module(module()..single((s) => Boom())),
      );

      expect(
        () => app.koin.getOrNull<Boom>(),
        throwsA(isA<InstanceCreationException>()),
      );
    });
  });

  group('unloadModule', () {
    test('disposes the singles it created', () {
      final disposed = <ComponentA>[];
      final m =
          module()
            ..single(
              (s) => ComponentA(),
            ).onClose(disposed.add, onDisposeUnitialized: () {});
      final app = koinApplication((app) => app.module(m));
      final a = app.koin.get<ComponentA>();

      app.koin.unloadModule(m);

      expect(disposed, [same(a)]);
    });
  });

  group('ScopeObserver', () {
    test('is notified when a scope is created and closed', () {
      final observer = RecordingScopeObserver();
      final app = koinApplication(
        (app) => app.module(module()..scope<Simple>((s) {})),
      );
      app.koin.withScopeObserver(observer);

      app.koin.createScope<Simple>('s1').close();

      expect(observer.events, ['create s1', 'close s1']);
    });
  });

  group('ProviderDefinition.binds', () {
    test('does not modify the list it receives', () {
      final types = <Type>[ComponentInterface2];

      module()
          .single((s) => Component1())
          .bind<ComponentInterface1>()
          .binds(types);

      expect(types, [ComponentInterface2]);
    });

    test('accepts a const list', () {
      expect(
        () =>
            module()
              ..single(
                (s) => Component1(),
              ).bind<ComponentInterface1>().binds(const [ComponentInterface2]),
        returnsNormally,
      );
    });
  });
}
