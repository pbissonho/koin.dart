/*
 * Copyright 2017-2018 the original author or authors.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import '../internal/exceptions.dart';
import 'package:collection/collection.dart';

import '../koin_dart.dart';
import '../module.dart';
import '../qualifier.dart';
import '../scope/scope.dart';
import '../scope/scope_definition.dart';
import 'package:meta/meta.dart';

///
/// Scope Registry
/// create/find scopes for Koin
///
class ScopeRegistry {
  final Koin koin;

  @protected
  @visibleForTesting
  Map<Qualifier, ScopeDefinition> scopeDefinitions =
      <Qualifier, ScopeDefinition>{};
  final _scopes = <String, Scope>{};

  Scope? _rootScope;
  Scope get rootScope => _rootScope!;

  /// Returns the number of definitions adding up from all scopes
  int size() {
    return scopeDefinitions.values
        .map<int>((scopeDefinition) => scopeDefinition.size())
        .sum;
  }

  ScopeRegistry(this.koin);

  void loadModules(Iterable<Module> modules) {
    for (var module in modules) {
      if (!module.isLoaded) {
        loadModule(module);
        module.isLoaded = true;
      } else {
        koin.logger.error("module '$module' already loaded!");
      }
    }
  }

  void loadModule(Module module) {
    declareScope(module.rootScope);
    declareScopes(module.scopeDefinitions);
  }

  void declareScopes(List<ScopeDefinition> list) {
    list.forEach(declareScope);
  }

  void declareScope(ScopeDefinition scopeDefinition) {
    declareDefinitions(scopeDefinition);
    declareInstances(scopeDefinition);
  }

  void declareInstances(ScopeDefinition scopeDefinition) {
    _scopes.values
        .where((it) => it.scopeDefinition == scopeDefinition)
        .forEach((it) => it.loadDefinitions(scopeDefinition));
  }

  void declareDefinitions(ScopeDefinition definition) {
    if (scopeDefinitions.containsKey(definition.qualifier)) {
      mergeDefinitions(definition);
    } else {
      scopeDefinitions[definition.qualifier] = definition.copy();
    }
  }

  void mergeDefinitions(ScopeDefinition definition) {
    final existing = scopeDefinitions[definition.qualifier];

    if (existing == null) {
      throw IllegalStateException(
        "Scope definition '$definition' not found in $scopeDefinitions",
      );
    }

    definition.definitions.forEach(existing.save);
  }

  void createRootScopeDefinition() {
    final scopeDefinition = ScopeDefinition.root();
    scopeDefinitions[ScopeDefinition.rootScopeQualifier] = scopeDefinition;
  }

  void createRootScope() {
    _rootScope ??= createScope(
      ScopeDefinition.rootScopeId,
      ScopeDefinition.rootScopeQualifier,
      null,
    );
  }

  Scope? getScopeOrNull(String scopeId) {
    return _scopes[scopeId];
  }

  Scope createScope(String scopeId, Qualifier qualifier, dynamic source) {
    if (_scopes.containsKey(scopeId)) {
      throw ScopeAlreadyCreatedException(
        "Scope with id '$scopeId' is already created",
      );
    }

    final scopeDefinition = scopeDefinitions[qualifier];

    if (scopeDefinition != null) {
      final createdScope = createScopeWithDefinition(
        scopeId,
        scopeDefinition,
        source,
      );
      _scopes[scopeId] = createdScope;
      for (final observer in koin.scopeObservers) {
        observer.onCreate(createdScope);
      }

      return createdScope;
    } else {
      throw NoScopeDefFoundException(
        "No Scope Definition found for qualifer '${qualifier.value}'",
      );
    }
  }

  Scope createScopeWithDefinition(
    String scopeId,
    ScopeDefinition scopeDefinition,
    dynamic source,
  ) {
    final scope = Scope(
      id: scopeId,
      scopeDefinition: scopeDefinition,
      koin: koin,
      source: source,
    );

    final root = _rootScope;
    final links = <Scope>[if (root != null) root];
    scope.create(links);
    return scope;
  }

  void deleteScopeByID(String scopeId) {
    _scopes.remove(scopeId);
  }

  void deleteScope(Scope scope) {
    if (_scopes.remove(scope.id) != null) {
      for (final observer in koin.scopeObservers) {
        observer.onClose(scope);
      }
    }
  }

  void close() {
    clearScopes();
    _scopes.clear();
    scopeDefinitions.clear();
    _rootScope = null;
  }

  /// Clears every scope, the most recently created first, so child scopes
  /// are cleared before the root scope their instances may depend on.
  void clearScopes() {
    for (final scope in _scopes.values.toList().reversed) {
      scope.clear();
    }
  }

  void unloadModules(Iterable<Module> modules) {
    modules.forEach(unloadModule);
  }

  void unloadModule(Module module) {
    var scopeDefinitions = List<ScopeDefinition>.from(module.scopeDefinitions)
      ..add(module.rootScope);
    scopeDefinitions.forEach(unloadDefinitions);
    module.isLoaded = false;
  }

  void unloadDefinitions(ScopeDefinition scopeDefinition) {
    unloadInstances(scopeDefinition);
    scopeDefinitions.values
        .firstWhereOrNull((it) => it == scopeDefinition)
        ?.unloadDefinitions(scopeDefinition);
  }

  void unloadInstances(ScopeDefinition scopeDefinition) {
    _scopes.values.where((it) => it.scopeDefinition == scopeDefinition).forEach(
      (it) {
        it.disposeInstances(scopeDefinition);
      },
    );
  }
}
