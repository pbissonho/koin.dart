import 'package:meta/meta.dart';

import '../qualifier.dart';

/// Identifies a definition inside a scope by its [type] and [qualifier].
///
/// Keys compare the [Type] objects themselves, so two classes with the same
/// name in different libraries never collide, and building a key does not
/// allocate a string on every lookup.
@immutable
final class DefinitionKey {
  final Type type;
  final Qualifier? qualifier;

  const DefinitionKey(this.type, [this.qualifier]);

  @override
  bool operator ==(Object other) =>
      other is DefinitionKey &&
      other.type == type &&
      other.qualifier == qualifier;

  @override
  int get hashCode => Object.hash(type, qualifier);

  @override
  String toString() => qualifier == null ? '$type' : '$type::$qualifier';
}
