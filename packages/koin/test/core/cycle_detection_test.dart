// A definition that (directly or indirectly) needs itself must fail with the
// full dependency path instead of overflowing the stack.
import 'package:koin/koin.dart';
import 'package:test/test.dart';

import '../components.dart';

class CycleA {
  CycleA(CycleB b);
}

class CycleB {
  CycleB(CycleC c);
}

class CycleC {
  CycleC(CycleA a);
}

class SelfRef {
  SelfRef(SelfRef other);
}

class Node {
  final Node? child;
  Node(this.child);

  int get depth => child == null ? 0 : child!.depth + 1;
}

Module cycleModule() =>
    module()
      ..single((s) => CycleA(s.get()))
      ..single((s) => CycleB(s.get()))
      ..single((s) => CycleC(s.get()))
      ..single((s) => SelfRef(s.get()))
      ..single((s) => ComponentA());

void main() {
  test('an indirect cycle reports the whole path', () {
    final app = koinApplication((app) => app.module(cycleModule()));

    expect(
      () => app.koin.get<CycleA>(),
      throwsA(
        isA<CircularDependencyException>().having(
          (e) => e.toString(),
          'message',
          contains('CycleA -> CycleB -> CycleC -> CycleA'),
        ),
      ),
    );
  });

  test('a definition that needs itself is reported', () {
    final app = koinApplication((app) => app.module(cycleModule()));

    expect(
      () => app.koin.get<SelfRef>(),
      throwsA(
        isA<CircularDependencyException>().having(
          (e) => e.toString(),
          'message',
          contains('SelfRef -> SelfRef'),
        ),
      ),
    );
  });

  test('the container keeps working after a cycle was detected', () {
    final app = koinApplication((app) => app.module(cycleModule()));

    expect(
      () => app.koin.get<CycleB>(),
      throwsA(isA<CircularDependencyException>()),
    );

    expect(app.koin.get<ComponentA>(), isA<ComponentA>());
    expect(
      () => app.koin.get<CycleB>(),
      throwsA(isA<CircularDependencyException>()),
    );
  });

  test('a factory may resolve itself recursively (e.g. to build a tree)', () {
    final app = koinApplication(
      (app) => app.module(
        module()..factoryWithParam<Node, int>(
          (s, depth) =>
              Node(depth == 0 ? null : s.getWithParam<Node, int>(depth - 1)),
        ),
      ),
    );

    expect(app.koin.getWithParam<Node, int>(3).depth, 3);
  });
}
