import '../definition/parameter.dart';
import '../../koin.dart';
import '../instance/instance_factory.dart';

///
/// Copyright 2017-2018 the original author or authors.
///
/// Licensed under the Apache License, Version 2.0 (the "License");
/// you may not use this file except in compliance with the License.
/// You may obtain a copy of the License at
///
///      http://www.apache.org/licenses/LICENSE-2.0
///
/// Unless required by applicable law or agreed to in writing, software
/// distributed under the License is distributed on an "AS IS" BASIS,
/// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
/// See the License for the specific language governing permissions and
/// limitations under the License.
///

import '../definition/definition_key.dart';
import '../measure.dart';
import '../registry/instance_registry.dart';
import 'package:collection/collection.dart';

import 'scope_definition.dart';

// ignore: one_member_abstracts
abstract class ScopeCallback {
  void onScopeClose();
}

class Scope with ScopedComponentMixin {
  final String id;
  final ScopeDefinition scopeDefinition;
  final Koin koin;
  final dynamic source;

  final Set<Scope> _linkedScope = <Scope>{};
  late final InstanceRegistry _instanceRegistry;
  bool _closed = false;

  bool get closed => _closed;
  List<ScopeCallback> callbacks = <ScopeCallback>[];

  Scope({
    required this.id,
    required this.koin,
    required this.scopeDefinition,
    this.source,
  }) {
    _instanceRegistry = InstanceRegistry(koin, this);
  }

  void create(List<Scope> links) {
    _instanceRegistry.create(Set.of(scopeDefinition.definitions));
    _linkedScope.addAll(links);
  }

  T getSource<T>() {
    if (source is T) {
      return source as T;
    } else {
      throw IllegalStateException(
        "Can't use Scope source for $T - source is:$source",
      );
    }
  }

  ///
  /// Add parent Scopes to allow instance resolution
  /// i.e: linkTo(scopeC) - allow to resolve instance
  /// to current scope and scope.
  ///
  /// @param scopes - Scopes to link with
  ///
  void linkTo(List<Scope> scopes) {
    if (!scopeDefinition.isRoot) {
      _linkedScope.addAll(scopes);
    } else {
      throw IllegalStateException("Can't add scope link to a root scope");
    }
  }

  ///
  /// Remove linked scope
  ////
  void unlink(List<Scope> scopes) {
    if (!scopeDefinition.isRoot) {
      _linkedScope.removeAll(scopes);
    } else {
      throw IllegalStateException("Can't remove scope link to a root scope");
    }
  }

  @override
  T get<T>([Qualifier? qualifier]) {
    final type = T;
    return getWithType(type, qualifier, emptyParameter());
  }

  @override
  T getWithParam<T, P>(P param, {Qualifier? qualifier}) {
    final type = T;
    return getWithType(type, qualifier, Parameter<P>(param));
  }

  @override
  S bindWithParam<S, K, P>(P param, {Qualifier? qualifier}) {
    return bindWithType<S>(K, S, Parameter<P>(param), qualifier: qualifier);
  }

  ///
  /// Get a Koin instance if available
  /// @param qualifier
  ///@param scope
  /// @param parameters
  ///
  ///@return instance of type T or null
  ///
  T? getOrNull<T>([Qualifier? qualifier, Parameter<Object?>? parameter]) {
    final type = T;
    return getWithTypeOrNull(type, qualifier, parameter);
  }

  ///
  /// Get a Koin instance if available
  /// @param qualifier
  /// @param scope
  /// @param parameters
  ///
  /// @return instance of type T or null
  ///
  T? getWithTypeOrNull<T>(
    Type type,
    Qualifier? qualifier,
    Parameter<Object?>? parameter,
  ) {
    // Only a missing definition yields null; errors thrown while creating the
    // instance propagate to the caller.
    if (!canResolve(type, qualifier)) return null;
    return getWithType(type, qualifier, parameter);
  }

  /// Whether instances of this scope may hold shared instances of [other]:
  /// [other] is this scope or a scope it is linked to, directly or not.
  ///
  /// Linked scopes are the scopes this one resolves from (the root scope and
  /// the ones passed to [linkTo]); they are expected to outlive it.
  bool canHoldInstancesOf(Scope other) {
    final visited = <Scope>{};
    final pending = [this];
    while (pending.isNotEmpty) {
      final scope = pending.removeLast();
      if (identical(scope, other)) return true;
      if (visited.add(scope)) pending.addAll(scope._linkedScope);
    }
    return false;
  }

  /// Whether this scope, one of its linked scopes or its source can provide
  /// an instance of [type] with [qualifier], without creating it.
  bool canResolve(Type type, Qualifier? qualifier) =>
      _instanceRegistry.contains(DefinitionKey(type, qualifier)) ||
      _linkedScope.any((scope) => scope.canResolve(type, qualifier)) ||
      (source != null && type == source.runtimeType);

  ///
  /// Get a Koin instance
  /// @param clazz
  /// @param qualifier
  /// @param parameters
  ///
  /// @return instance of type T
  ///
  T getWithType<T>(
    Type type,
    Qualifier? qualifier,
    Parameter<Object?>? parameter,
  ) {
    if (koin.logger.isAt(Level.debug)) {
      final result = Measure.measureDuration(() {
        return resolveInstance<T>(type, qualifier, parameter);
      });
      koin.loggerObserver.onResolve(
        type.toString(),
        result.duration.toString(),
      );
      return result.result;
    } else {
      return resolveInstance<T>(type, qualifier, parameter);
    }
  }

  T resolveInstance<T>(
    Type type,
    Qualifier? qualifier,
    Parameter<Object?>? parameter,
  ) {
    if (_closed) {
      throw ClosedScopeException('Scope $id is closed');
    }

    final key = DefinitionKey(type, qualifier);

    final instance = _instanceRegistry.resolveInstance<T>(key, parameter);

    if (instance != null) return instance;
    final inOtherScope = findInOtherScope<T>(type, qualifier, parameter);
    if (inOtherScope != null) return inOtherScope;

    final fromSource = getFromSource<T>(type);

    if (fromSource == null) {
      final qualifierString =
          qualifier != null ? " & qualifier:'$qualifier'" : '';
      throw NoBeanDefFoundException(
        """
No definition found for class:'$type'$qualifierString. Check your definitions!""",
      );
    }
    return fromSource;
  }

  T? getFromSource<T>(Type type) {
    if (type == source.runtimeType) {
      return source as T;
    } else {
      return null;
    }
  }

  T? findInOtherScope<T>(
    Type type,
    Qualifier? qualifier,
    Parameter<Object?>? parameter,
  ) {
    // Look the definition up first and create the instance once, in the
    // scope that owns it.
    final scope = _linkedScope.firstWhereOrNull(
      (scope) => scope.canResolve(type, qualifier),
    );

    return scope?.getWithType<T>(type, qualifier, parameter);
  }

  void createEagerInstances() {
    if (scopeDefinition.isRoot) {
      _instanceRegistry.createEagerInstances();
    }
  }

  /// Declare a component definition from the given [instance]
  /// This result of declaring a scoped/single definition of type [T], returning the given instance
  /// (single definition of th current scope is root)
  ///
  /// [instance] The instance you're declaring.
  /// [qualifier] Qualifier for this declaration
  /// [secondaryTypes] List of secondary bound types
  /// [override] Allows to override a previous declaration of the same type
  /// (default to false).
  ///
  void declare<T>(
    T instance, {
    Qualifier? qualifier,
    required List<Type> secondaryTypes,
    bool override = false,
  }) {
    var definition = scopeDefinition.saveNewDefinition(
      instance,
      qualifier,
      secondaryTypes,
      override: override,
    );
    _instanceRegistry.saveDefinition(definition, override: true);
  }

  ///
  ///Get current Koin instance
  ///
  Koin getKoin() => koin;

  ///
  /// Get Scope
  ///@param scopeID
  ///
  Scope getScope(String scopeID) => getKoin().getScope(scopeID);

  ///
  /// Register a callback for this Scope Instance
  ///
  void registerCallback(ScopeCallback callback) {
    callbacks.add(callback);
  }

  ///
  ///Get a all instance for given inferred class (in primary or secondary type)
  ///
  /// @return list of instances of type T
  ///
  List<T> getAll<T>() => getAllWithType(T);

  ///
  /// Get a all instance for given class (in primary or secondary type)
  /// @param clazz T
  ///
  /// @return list of instances of type T
  ///
  List<T> getAllWithType<T>(Type type) => _instanceRegistry.getAllByType(type);

  /// Returns all InstanceFactory's scope.
  List<InstanceFactory<Object?>> getAllInstanceFactory<T>() {
    return _instanceRegistry.getAllFactoryAsList();
  }

  ///
  /// Get instance of primary type T and secondary type S
  /// (not for scoped instances)
  ///
  ///@return instance of type S
  ///
  @override
  S bind<S, T>([Qualifier? qualifier]) {
    return bindWithType<S>(T, S, emptyParameter(), qualifier: qualifier);
  }

  ///
  /// Get instance of primary type P and secondary type S
  /// (not for scoped instances)
  ///
  /// @return instance of type S
  ///
  /// When [qualifier] is given, only a definition with that qualifier matches.
  S bindWithType<S>(
    Type primaryType,
    Type secondaryType,
    Parameter<Object?>? parameter, {
    Qualifier? qualifier,
  }) {
    final definition = _instanceRegistry.bind<S?>(
      primaryType,
      secondaryType,
      parameter,
      qualifier: qualifier,
    );

    if (definition == null) {
      throw NoBeanDefFoundException("""
      No definition found to bind class:'${primaryType.toString()}' & secondary 
      type:'${secondaryType.toString()}'. Check your definitions!""");
    } else {
      return definition;
    }
  }

  ///
  /// Close all instances from this scope
  ///
  void close() {
    clear();
    koin.scopeRegistry.deleteScope(this);
  }

  void clear() {
    _closed = true;
    if (koin.logger.isAt(Level.debug)) koin.logger.info("closing scope:'$id'");

    // call on close from callbacks
    for (var callback in callbacks) {
      callback.onScopeClose();
    }
    callbacks.clear();

    _instanceRegistry.close();
  }

  @override
  String toString() {
    return '[$id]';
  }

  void disposeInstances(ScopeDefinition scopeDefinition) {
    scopeDefinition.definitions.forEach(_instanceRegistry.disposeDefinition);
  }

  void loadDefinitions(ScopeDefinition scopeDefinition) {
    scopeDefinition.definitions.forEach(_instanceRegistry.createDefinition);
  }

  @override
  Scope get componentScope => this;
}
