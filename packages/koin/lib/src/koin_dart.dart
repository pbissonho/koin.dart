import 'package:meta/meta.dart';
import 'definition/parameter.dart';
import 'internal/exceptions.dart';

import 'koin_component.dart';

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

import 'instance/resolution_stack.dart';
import 'logger.dart';
import 'module.dart';
import 'observer/observer.dart';
import 'scope/scope_definition.dart';
import '../scope_instance.dart';
import 'qualifier.dart';
import 'registry/scope_registry.dart';
import 'scope/scope.dart';

///
/// Gather main features to use on Koin context
///
class Koin with ScopedComponentMixin {
  late final ScopeRegistry _scopeRegistry;
  late Logger logger;
  late LoggerObserver loggerObserver;

  /// Detects circular dependencies while instances are created.
  @internal
  final ResolutionStack resolutionStack = ResolutionStack();
  final Set<ScopeObserver> _scopeObserves = <ScopeObserver>{};
  final Set<Module> _modules = <Module>{};

  /// Registers [scopeObserver] to be notified when scopes are created and
  /// closed.
  void withScopeObserver(ScopeObserver scopeObserver) {
    _scopeObserves.add(scopeObserver);
  }

  /// The observers registered with [withScopeObserver].
  Iterable<ScopeObserver> get scopeObservers => _scopeObserves;

  ScopeRegistry get scopeRegistry => _scopeRegistry;

  Koin() {
    _scopeRegistry = ScopeRegistry(this);
    logger = Logger.empty(Level.debug);
    loggerObserver = LoggerObserver(this);
  }

  ///
  /// Get a Koin instance if available with return instance of type T or null.
  ///
  T? getOrNull<T>([Qualifier? qualifier, Parameter<Object?>? parameter]) {
    return _scopeRegistry.rootScope.getOrNull<T>(qualifier, parameter);
  }

  ///
  /// Get instance of primary type [primaryType] and return as secondary
  /// type [S]
  /// (not for scoped instances)
  ///
  /// @return instance of type [S]
  ///
  S bindWithType<S>(
    Type secondaryType,
    Type primaryType, [
    Parameter<Object?>? parameter,
  ]) {
    return _scopeRegistry.rootScope.bindWithType(
      primaryType,
      secondaryType,
      parameter,
    );
  }

  @override
  S bindWithParam<S, K, P>(P param, {Qualifier? qualifier}) {
    return _scopeRegistry.rootScope.bindWithParam<S, K, P>(
      param,
      qualifier: qualifier,
    );
  }

  ///
  /// Declare a component definition from the given instance
  /// This result of declaring a single definition of type T, returning
  /// the given instance
  ///
  void declare<T>(
    T instance, {
    Qualifier? qualifier,
    List<Type> secondaryTypes = const <Type>[],
    bool override = false,
  }) {
    _scopeRegistry.rootScope.declare(
      instance,
      qualifier: qualifier,
      secondaryTypes: secondaryTypes,
      override: override,
    );
  }

  ///
  /// Get a all instance for given inferred class (in primary or secondary type)
  ///
  /// @return list of instances of type T
  ///
  List<T> getAll<T>() {
    return _scopeRegistry.rootScope.getAll<T>();
  }

  void createEagerInstances() {
    createContextIfNeeded();
    _scopeRegistry.rootScope.createEagerInstances();
  }

  void createContextIfNeeded() {
    _scopeRegistry.createRootScope();
  }

  ///
  /// Create a Scope instance
  ///
  Scope createScope<T>(String scopeId, [dynamic source]) {
    return _createScope(scopeId, TypeQualifier(T), source);
  }

  // Returns whether or not there is a definition for [qualifier].
  Scope createScopeWithQualifier(
    String scopeId,
    Qualifier qualifier, [
    dynamic source,
  ]) {
    return _createScope(scopeId, qualifier, source);
  }

  ///
  /// Create a Scope instance
  ///
  Scope createScopeWithSource<T>(String scopeId, dynamic source) =>
      _createScope(scopeId, TypeQualifier(T), source);

  Scope createScopeT2<T>() => _createScope(T.scopeId, TypeQualifier(T), null);

  Scope _createScope(String scopeId, Qualifier qualifier, dynamic source) {
    if (logger.isAt(Level.debug)) {
      logger.debug('!- create scope - id:$scopeId q:$qualifier');
    }
    return _scopeRegistry.createScope(scopeId, qualifier, source);
  }

  ///
  /// Get or Create a Scope instance
  ///
  Scope getOrCreateScope<T>(String scopeId) {
    var scope = _scopeRegistry.getScopeOrNull(scopeId);
    if (scope == null) {
      return createScopeWithQualifier(scopeId, named<T>());
    }
    return scope;
  }

  ///
  /// Get or Create a Scope instance
  ///
  Scope getOrCreateScopeQualifier(String scopeId, Qualifier qualifier) {
    var scope = _scopeRegistry.getScopeOrNull(scopeId);
    if (scope == null) {
      return createScopeWithQualifier(scopeId, qualifier);
    }
    return scope;
  }

  ///
  /// Get a scope instance by id.
  ///
  Scope getScope(String scopeId) {
    var scope = _scopeRegistry.getScopeOrNull(scopeId);
    if (scope == null) {
      throw ScopeNotCreatedException("No scope found for id '$scopeId'");
    } else {
      return scope;
    }
  }

  ///
  /// get a scope instance
  /// @param scopeId
  ///
  Scope? getScopeOrNull(String scopeId) {
    return _scopeRegistry.getScopeOrNull(scopeId);
  }

  ///
  /// Delete a scope instance
  ///
  void deleteScope(String scopeId) {
    _scopeRegistry.deleteScopeByID(scopeId);
  }

  ///
  /// Close all resources from context
  ///
  void close() {
    for (var m in _modules) {
      m.isLoaded = false;
    }
    _modules.clear();
    _scopeRegistry.close();
  }

  void loadModules(List<Module> modules) {
    _modules.addAll(modules);
    _scopeRegistry.loadModules(modules);
  }

  void loadModule(Module module) {
    _modules.add(module);
    _scopeRegistry.loadModule(module);
  }

  void loadScopeDefinition(ScopeDefinition scopeDefinition) {
    _scopeRegistry.declareScope(scopeDefinition);
  }

  void unloadModule(Module module) {
    _scopeRegistry.unloadModule(module);
    _modules.remove(module);
  }

  void unloadModules(List<Module> modules) {
    _scopeRegistry.unloadModules(modules);
    _modules.removeAll(modules);
  }

  void createRootScope() {
    _scopeRegistry.createRootScope();
  }

  @override
  Scope get componentScope => _scopeRegistry.rootScope;
}
