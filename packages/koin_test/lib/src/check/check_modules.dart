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

import 'package:koin/koin.dart';
import 'check_module_dsl.dart';
import 'package:koin/internals.dart';

extension KoinApplicationExt on KoinApplication {
  void checkModules(CheckParameters? checkParameters) {
    koin.checkModules(checkParameters);
  }
}

void checkModules(
  Level level,
  CheckParameters? checkParameters,
  void Function(KoinApplication app) appDeclaration,
) {
  koinApplication(appDeclaration)
    ..logger(Logger.print(level))
    ..checkModules(checkParameters);
}

extension KoinExt on Koin {
  ///
  /// Check all definition's dependencies - start all modules and check if definitions can run
  ///
  void checkModules(CheckParameters? checkParameters) {
    logger.info('[Check] checking current modules ...');

    final allParameters = makeParameters(checkParameters);
    checkScopedDefinitions(allParameters);

    close();

    logger.info('[Check] modules checked');
  }

  Map<CheckedComponent, Parameter<Object?>> makeParameters(
    CheckParameters? checkParameters,
  ) {
    final bindings = CheckParameters();
    //bindings.koin = this;

    bindings.creators.clear();
    bindings.addAll(checkParameters?.creators);

    return bindings.creators;
  }

  void checkScopedDefinitions(
    Map<CheckedComponent, Parameter<Object?>> allParameters,
  ) {
    // koin_test is part of the koin project and needs the registry's scope
    // definitions to check them.
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    for (var scopeDefinition in scopeRegistry.scopeDefinitions.values) {
      runScope(scopeDefinition, allParameters);
    }
  }

  void runScope(
    ScopeDefinition scopeDefinition,
    Map<CheckedComponent, Parameter<Object?>> allParameters,
  ) {
    var scope = getOrCreateScopeQualifier(
      scopeDefinition.qualifier.value,
      scopeDefinition.qualifier,
    );

    for (var it in scope.scopeDefinition.definitions) {
      runDefinition(allParameters, it, scope);
    }
  }
}

void runDefinition(
  Map<CheckedComponent, Parameter<Object?>> allParameters,
  ProviderDefinition<Object?> it,
  Scope scope,
) {
  var parameters =
      allParameters[CheckedComponent(it.qualifier, it.primaryType)];
  parameters ??= emptyParameter();

  scope.getWithType<Object?>(it.primaryType, it.qualifier, parameters);
}
