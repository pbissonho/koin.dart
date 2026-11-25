// A shared instance (single or scoped) must not hold a shared instance of a
// scope that can be closed before it: when that scope closes, the holder keeps
// a disposed object ("captive dependency").
//
// Rule: while a shared instance of scope P is created, it may only receive
// shared instances owned by P or by the scopes P is linked to.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

class SessionScope {}

class ScopeA {}

class ScopeB {}

Matcher captive({required String holder, required String captured}) => throwsA(
  isA<CaptiveDependencyException>()
      .having((e) => e.holderType, 'holderType', holder)
      .having((e) => e.capturedType, 'capturedType', captured),
);

void main() {
  test('a root single cannot hold an instance of a child scope', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..single((s) => ComponentB(s.getScope('session').get()))
              ..scope<SessionScope>((s) => s.scoped((s) => ComponentA())),
          ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(
      () => koin.get<ComponentB>(),
      captive(holder: 'ComponentB', captured: 'ComponentA'),
    );
  });

  test('the error names both types and both scopes', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..single((s) => ComponentB(s.getScope('session').get()))
              ..scope<SessionScope>((s) => s.scoped((s) => ComponentA())),
          ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(
      () => koin.get<ComponentB>(),
      throwsA(
        isA<CaptiveDependencyException>().having(
          (e) => e.toString(),
          'message',
          allOf(
            contains('ComponentB'),
            contains('ComponentA'),
            contains("'session'"),
            contains("'-Root-'"),
          ),
        ),
      ),
    );
  });

  test('a captive dependency is found through an intermediate factory', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..single((s) => ComponentC(s.getScope('session').get()))
              ..scope<SessionScope>((s) {
                s.factory((s) => ComponentB(s.get()));
                s.scoped((s) => ComponentA());
              }),
          ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(
      () => koin.get<ComponentC>(),
      captive(holder: 'ComponentC', captured: 'ComponentA'),
    );
  });

  test('a scoped instance cannot hold an instance of a sibling scope', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()..scope<SessionScope>((s) {
              s.scoped((s) => ComponentA());
              s.scoped((s) => ComponentB(s.getScope('second').get()));
            }),
          ),
        ).koin;
    final first = koin.createScope<SessionScope>('first');
    koin.createScope<SessionScope>('second');

    expect(
      () => first.get<ComponentB>(),
      captive(holder: 'ComponentB', captured: 'ComponentA'),
    );
  });

  test('a scoped instance may hold a root single', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..single((s) => ComponentA())
              ..scope<SessionScope>(
                (s) => s.scoped((s) => ComponentB(s.get())),
              ),
          ),
        ).koin;

    final b = koin.createScope<SessionScope>('session').get<ComponentB>();

    expect(b.a, same(koin.get<ComponentA>()));
  });

  test('a scoped instance may hold an instance of a linked scope', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..scope<ScopeA>((s) => s.scoped((s) => ComponentB(s.get())))
              ..scope<ScopeB>((s) => s.scoped((s) => ComponentA())),
          ),
        ).koin;
    final a = koin.createScope<ScopeA>('a');
    final b = koin.createScope<ScopeB>('b');
    a.linkTo([b]);

    expect(a.get<ComponentB>().a, same(b.get<ComponentA>()));
  });

  test('a root factory may use an instance of a child scope', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..factory((s) => ComponentB(s.getScope('session').get()))
              ..scope<SessionScope>((s) => s.scoped((s) => ComponentA())),
          ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(koin.get<ComponentB>(), isA<ComponentB>());
  });

  test('the check can be turned off with allowCaptiveDependencies()', () {
    final koin =
        koinApplication(
          (app) =>
              app
                ..allowCaptiveDependencies()
                ..module(
                  module()
                    ..single((s) => ComponentB(s.getScope('session').get()))
                    ..scope<SessionScope>((s) => s.scoped((s) => ComponentA())),
                ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(koin.get<ComponentB>(), isA<ComponentB>());
  });

  test('the container keeps working after a captive dependency', () {
    final koin =
        koinApplication(
          (app) => app.module(
            module()
              ..single((s) => ComponentB(s.getScope('session').get()))
              ..single((s) => ComponentC(ComponentB(ComponentA())))
              ..scope<SessionScope>((s) => s.scoped((s) => ComponentA())),
          ),
        ).koin;
    koin.createScope<SessionScope>('session');

    expect(
      () => koin.get<ComponentB>(),
      throwsA(isA<CaptiveDependencyException>()),
    );
    expect(koin.get<ComponentC>(), isA<ComponentC>());
    expect(
      () => koin.get<ComponentB>(),
      throwsA(isA<CaptiveDependencyException>()),
    );
  });
}
