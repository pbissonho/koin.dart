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

/// A problem in how definitions depend on each other, found while an instance
/// is created. Never wrapped in an [InstanceCreationException].
abstract class DependencyGraphException extends KoinException {
  DependencyGraphException(super.msg);
}

/// Thrown when a definition needs itself, directly or through other
/// definitions.
class CircularDependencyException extends DependencyGraphException {
  /// The types being created, from the first one to the one requested again.
  final List<Type> path;

  CircularDependencyException(this.path)
    : super('Circular dependency detected: ${path.join(' -> ')}');
}

/// Thrown when a shared instance (single or scoped) would hold a shared
/// instance of a scope that can be closed before it.
///
/// A shared instance of a scope may only receive shared instances of that
/// scope or of the scopes it is linked to (the root scope, or scopes passed to
/// `Scope.linkTo`). Turn the check off with
/// `KoinApplication.allowCaptiveDependencies()`.
class CaptiveDependencyException extends DependencyGraphException {
  /// The type of the instance being created that would hold the other one.
  final String holderType;

  /// The id of the scope that owns the holder.
  final String holderScopeId;

  /// The type of the instance that would be captured.
  final String capturedType;

  /// The id of the scope that owns the captured instance.
  final String capturedScopeId;

  CaptiveDependencyException({
    required this.holderType,
    required this.holderScopeId,
    required this.capturedType,
    required this.capturedScopeId,
  }) : super(
         "'$holderType' (scope '$holderScopeId') would hold '$capturedType' "
         "from scope '$capturedScopeId', which can be closed before it and "
         'leave a disposed instance behind. Resolve it from a scope that '
         "lives as long as '$holderType', link scope '$holderScopeId' to "
         "'$capturedScopeId' with linkTo, or make '$holderType' a factory.",
       );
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
