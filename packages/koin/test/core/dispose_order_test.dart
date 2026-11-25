// Instances are disposed in the reverse order of their creation, so an
// instance is always disposed before the instances it depends on.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

void main() {
  test('closing disposes dependants before their dependencies', () {
    final disposed = <String>[];
    final app = koinApplication(
      (app) => app.module(
        module()
          // Registered first, but created second: B's definition needs it.
          ..single(
            (s) => ComponentA(),
          ).onClose((_) => disposed.add('A'), onDisposeUnitialized: () {})
          ..single(
            (s) => ComponentB(s.get()),
          ).onClose((_) => disposed.add('B'), onDisposeUnitialized: () {}),
      ),
    );
    app.koin.get<ComponentB>();

    app.close();

    expect(disposed, ['B', 'A']);
  });

  test('closing Koin closes child scopes before the root scope', () {
    final disposed = <String>[];
    final app = koinApplication(
      (app) => app.module(
        module()
          ..single(
            (s) => ComponentA(),
          ).onClose((_) => disposed.add('A'), onDisposeUnitialized: () {})
          ..scope<Simple>((s) {
            s
                .scoped((s) => ComponentB(s.get()))
                .onClose((_) => disposed.add('B'), onDisposeUnitialized: () {});
          }),
      ),
    );
    app.koin.createScope<Simple>('child').get<ComponentB>();

    app.close();

    expect(disposed, ['B', 'A']);
  });

  test('a single bound to several types is disposed once', () {
    final disposed = <String>[];
    final app = koinApplication(
      (app) => app.module(
        module()
          ..single((s) => Component1()).bind<ComponentInterface1>().onClose(
            (_) => disposed.add('1'),
            onDisposeUnitialized: () {},
          ),
      ),
    );
    app.koin.get<ComponentInterface1>();

    app.close();

    expect(disposed, ['1']);
  });
}
