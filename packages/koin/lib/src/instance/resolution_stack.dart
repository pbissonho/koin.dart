import 'package:meta/meta.dart';

import '../internal/exceptions.dart';
import 'instance_factory.dart';

/// Tracks the instance factories that are creating an instance right now, to
/// detect circular dependencies before they overflow the stack.
///
/// One stack exists per [Koin] container.
@internal
class ResolutionStack {
  final _creating = <InstanceFactory<Object?>>[];

  /// Runs [create] for [factory] and returns its result.
  ///
  /// Throws a [CircularDependencyException] when [factory] is already creating
  /// an instance further up the stack and does not allow recursive creation.
  T track<T>(InstanceFactory<Object?> factory, T Function() create) {
    final index = _creating.indexWhere((it) => identical(it, factory));
    if (index != -1 && !factory.allowsRecursiveCreation) {
      throw CircularDependencyException([
        for (final it in _creating.skip(index)) it.beanDefinition.primaryType,
        factory.beanDefinition.primaryType,
      ]);
    }

    _creating.add(factory);
    try {
      return create();
    } finally {
      _creating.removeLast();
    }
  }
}
