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
 * */

import 'package:meta/meta.dart';

/// Help qualify a component
@immutable
abstract class Qualifier {
  final String _value;

  /// Get the qualifier value.
  String get value => _value;

  /// Help qualify a component
  Qualifier(this._value);
}

/// Give a String qualifier
Qualifier named<T>([String? name]) {
  if (name == null) {
    return TypeQualifier(T);
  }
  return StringQualifier(name);
}

/// Give a String qualifier
Qualifier qualifier<T>([String? name]) {
  if (name == null) {
    return TypeQualifier(T);
  }
  return StringQualifier(name);
}

/// String Qualifier
class StringQualifier extends Qualifier {
  /// String Qualifier
  StringQualifier(super.value);

  @override
  bool operator ==(Object other) =>
      other is StringQualifier && other._value == _value;

  @override
  int get hashCode => Object.hash(StringQualifier, _value);

  @override
  String toString() {
    return _value;
  }
}

/// Type Qualifier
class TypeQualifier<T> extends Qualifier {
  final T _type;

  /// Type Qualifier
  TypeQualifier(this._type) : super('q:$_type');

  // Compared by the type itself: two classes with the same name in different
  // libraries are different qualifiers.
  @override
  bool operator ==(Object other) =>
      other is TypeQualifier && other._type == _type;

  @override
  int get hashCode => Object.hash(TypeQualifier, _type);

  @override
  String toString() {
    return _type.toString();
  }
}
