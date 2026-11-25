import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../internal/exceptions.dart';
import '../scope/scope.dart';
import 'instance_factory.dart';

/// An instance factory creating an instance for the scope that owns it.
class _Frame {
  final InstanceFactory<Object?> factory;
  final Scope scope;

  _Frame(this.factory, this.scope);
}

/// Tracks the instance factories that are creating an instance right now.
///
/// It detects, before they cause harm:
/// * circular dependencies, which would overflow the stack;
/// * captive dependencies: a shared instance receiving a shared instance of
///   a scope that can be closed before it.
///
/// One stack exists per [Koin] container.
@internal
class ResolutionStack {
  final _creating = <_Frame>[];

  /// Whether to throw [CaptiveDependencyException]; see
  /// `KoinApplication.allowCaptiveDependencies`.
  bool checksCaptiveDependencies = true;

  /// Runs [create] for [factory], owned by [scope], and returns its result.
  ///
  /// Throws a [CircularDependencyException] when [factory] hands out a shared
  /// instance and is already creating it further up the stack.
  T track<T>(
    InstanceFactory<Object?> factory,
    Scope scope,
    T Function() create,
  ) {
    final index = _creating.indexWhere((it) => identical(it.factory, factory));
    if (index != -1 && factory.isShared) {
      throw CircularDependencyException([
        for (final frame in _creating.skip(index))
          frame.factory.beanDefinition.primaryType,
        factory.beanDefinition.primaryType,
      ]);
    }

    _creating.add(_Frame(factory, scope));
    try {
      return create();
    } finally {
      _creating.removeLast();
    }
  }

  /// Checks that the shared instance of [factory], owned by [owner], may be
  /// given to the shared instance currently being created, if any.
  ///
  /// Throws a [CaptiveDependencyException] when the scope creating that
  /// shared instance cannot rely on [owner] staying open as long as it does.
  void checkCapture(InstanceFactory<Object?> factory, Scope owner) {
    if (!checksCaptiveDependencies || _creating.isEmpty) return;

    // The closest shared instance being created will keep what it receives,
    // possibly through factory instances created in between.
    final holder = _creating.lastWhereOrNull((it) => it.factory.isShared);
    if (holder == null || holder.scope.canHoldInstancesOf(owner)) return;

    throw CaptiveDependencyException(
      holderType: '${holder.factory.beanDefinition.primaryType}',
      holderScopeId: holder.scope.id,
      capturedType: '${factory.beanDefinition.primaryType}',
      capturedScopeId: owner.id,
    );
  }
}
