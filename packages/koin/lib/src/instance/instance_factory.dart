/*
 * Copyright 2017-2018 the original author or authors.
 *
 * Licensed under the Apache License, Version 2.0 (the 'License');
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an 'AS IS' BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import '../internal/exceptions.dart';

import '../definition/provider_definition.dart';
import '../koin_dart.dart';
import 'instance_context.dart';

///
/// Koin Instance Holder
/// create/get/release an instance of given definition
///
abstract class InstanceFactory<T> {
  final Koin koin;
  final ProviderDefinition<T> beanDefinition;

  InstanceFactory({required this.koin, required this.beanDefinition});

  ///
  /// Retrieve an instance
  /// @param context
  /// @return T
  ///
  T get(InstanceContext context);

  ///
  /// Create an instance
  /// @param context
  /// @return T
  ///
  T createState(InstanceContext context) {
    try {
      final parameter = context.parameter;
      koin.loggerObserver.onCreate(this);
      return koin.resolutionStack.track(
        this,
        context.scope,
        () => beanDefinition.definition.create(parameter, context.scope),
      );
    } on DependencyGraphException {
      // Already describes the whole path; wrapping it at every level of the
      // cycle would only bury it.
      rethrow;
    } catch (error, stackTrace) {
      koin.logger.error(
        'Instance creation error: could not create instance for '
        '$beanDefinition: $error',
      );
      // Keep the original error and stack trace so the failing line inside
      // the definition stays visible.
      Error.throwWithStackTrace(
        InstanceCreationException(
          'Could not create instance for $beanDefinition',
          error.toString(),
          cause: error,
        ),
        stackTrace,
      );
    }
  }

  /// Whether every request gets the same instance (single and scoped
  /// definitions), as opposed to a new one (factory definitions).
  ///
  /// A shared instance cannot be requested while it is being created (a
  /// circular dependency) and cannot hold shared instances of a scope that
  /// may be closed before it (a captive dependency).
  bool get isShared;

  ///
  /// Release the held instance (if hold)
  ///
  void dispose();
}
