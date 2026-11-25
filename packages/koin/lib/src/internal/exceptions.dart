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

abstract class KoinException implements Exception {
  final String msg;
  KoinException(this.msg);

  @override
  String toString() {
    return '''
---- Koin Exception -----
Type: $runtimeType:
Message: $msg''';
  }
}

class ClosedScopeException extends KoinException {
  ClosedScopeException(super.msg);
}

class DefinitionOverrideException extends KoinException {
  DefinitionOverrideException(super.msg);
}

class DefinitionParameterException extends KoinException {
  DefinitionParameterException(super.msg);
}

class InstanceCreationException extends KoinException {
  /// The message of [cause].
  final String exceptionMessage;

  /// The error thrown by the definition while creating the instance.
  final Object? cause;

  InstanceCreationException(String msg, this.exceptionMessage, {this.cause})
    : super('$msg : $exceptionMessage');
}

/// Thrown when a definition needs itself, directly or through other
/// definitions.
class CircularDependencyException extends KoinException {
  /// The types being created, from the first one to the one requested again.
  final List<Type> path;

  CircularDependencyException(this.path)
    : super('Circular dependency detected: ${path.join(' -> ')}');
}

class KoinAppAlreadyStartedException extends KoinException {
  KoinAppAlreadyStartedException(super.msg);
}

class MissingPropertyException extends KoinException {
  MissingPropertyException(super.msg);
}

class NoBeanDefFoundException extends KoinException {
  NoBeanDefFoundException(super.msg);
}

class NoParameterFoundException extends KoinException {
  NoParameterFoundException(super.msg);
}

class NoScopeDefFoundException extends KoinException {
  NoScopeDefFoundException(super.msg);
}

class ScopeAlreadyCreatedException extends KoinException {
  ScopeAlreadyCreatedException(super.msg);
}

class ScopeNotCreatedException extends KoinException {
  ScopeNotCreatedException(super.msg);
}

class IllegalStateException extends KoinException {
  IllegalStateException(super.msg);
}
