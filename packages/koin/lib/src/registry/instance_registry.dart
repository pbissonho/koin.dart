import '../definition/parameter.dart';
import '../internal/exceptions.dart';
import 'package:collection/collection.dart';

import '../scope/scope.dart';

import '../koin_dart.dart';
import '../definition/definition_key.dart';
import '../definition/provider_definition.dart';
import '../instance/instance_factory.dart';
import '../instance/instance_context.dart';
import '../instance/single_instance_factory.dart';
import '../instance/factory_instance_factory.dart';
import '../logger.dart';
import '../qualifier.dart';

// Creates and manages instance factorys.
class InstanceRegistry {
  final Koin koin;
  final Scope _scope;

  final _instances = <DefinitionKey, InstanceFactory<Object?>>{};

  /// Singles in the order their instance was created. An instance is created
  /// after the instances it depends on, so disposing in reverse order never
  /// disposes a dependency before its dependants.
  final _creationOrder = <InstanceFactory<Object?>>[];

  InstanceRegistry(this.koin, this._scope);

  void create(Set<ProviderDefinition<Object?>> definitions) {
    for (var definition in definitions) {
      if (koin.logger.isAt(Level.debug)) {
        koin.logger.debug(
          _scope.scopeDefinition.isRoot
              ? '- $definition'
              : 'scope -> $definition',
        );
      }
      saveDefinition(definition, override: false);
    }
  }

  void saveDefinition(
    ProviderDefinition<Object?> definition, {
    bool override = false,
  }) {
    var defOverride = definition.options.override || override;
    var instanceFactory = createInstanceFactory(koin, definition);
    saveInstance(
      DefinitionKey(definition.primaryType, definition.qualifier),
      instanceFactory,
      override: defOverride,
    );

    for (var secondary in definition.secondaryTypes) {
      if (defOverride) {
        saveInstance(
          DefinitionKey(secondary, definition.qualifier),
          instanceFactory,
          override: defOverride,
        );
      } else {
        saveInstanceIfPossible(
          DefinitionKey(secondary, definition.qualifier),
          instanceFactory,
        );
      }
    }
  }

  InstanceFactory<Object?> createInstanceFactory(
    Koin koin,
    ProviderDefinition<Object?> definition,
  ) {
    InstanceFactory<Object?> instance;

    switch (definition.kind) {
      case Kind.single:
        instance = SingleInstanceFactory(
          koin,
          definition,
          onCreated: _creationOrder.add,
        );
        break;
      case Kind.factory:
        instance = FactoryInstanceFactory(koin, definition);
        break;
    }

    return instance;
  }

  void saveInstance(
    DefinitionKey key,
    InstanceFactory<Object?> factory, {
    bool override = false,
  }) {
    if (_instances.containsKey(key) && !override) {
      throw IllegalStateException(
        "InstanceRegistry already contains index '$key'",
      );
    } else {
      _instances[key] = factory;
    }
  }

  void saveInstanceIfPossible(
    DefinitionKey key,
    InstanceFactory<Object?> factory,
  ) {
    if (!_instances.containsKey(key)) {
      _instances[key] = factory;
    }
  }

  T? resolveInstance<T>(DefinitionKey key, Parameter<Object?>? parameter) {
    // TODO
    // Validar
    var instance = _instances[key]?.get(defaultInstanceContext(parameter));
    return instance != null ? instance as T : null;
  }

  InstanceContext defaultInstanceContext(Parameter<Object?>? parameter) {
    return InstanceContext(koin: koin, scope: _scope, parameter: parameter);
  }

  /// Disposes every factory once: created singles in reverse creation order,
  /// then the rest.
  void close() {
    // A factory is stored once per bound type.
    final remaining = _instances.values.toSet();
    for (final factory in _creationOrder.reversed) {
      // Skip factories that were replaced or already disposed.
      if (remaining.remove(factory)) factory.dispose();
    }
    for (final factory in remaining) {
      factory.dispose();
    }
    _creationOrder.clear();
    _instances.clear();
  }

  void createEagerInstances() {
    _instances.values
        .whereType<SingleInstanceFactory<Object?>>()
        .where((instance) => instance.beanDefinition.options.isCreatedAtStart)
        .forEach(
          (instance) =>
              instance.get(InstanceContext(koin: koin, scope: _scope)),
        );
  }

  List<T> getAllByType<T>(Type type) {
    var instancesSet = _instances.values.toSet();

    var potencialKeys = instancesSet.where(
      (instance) => instance.beanDefinition.hasType(type),
    );

    return potencialKeys
        .map((instance) => instance.get(defaultInstanceContext(null)) as T)
        .toList();
  }

  List<InstanceFactory<Object?>> getAllFactoryAsList() =>
      _instances.values.toList();

  /// Whether a definition is registered under [key].
  bool contains(DefinitionKey key) => _instances.containsKey(key);

  S bind<S>(
    Type primaryType,
    Type secondaryType,
    Parameter<Object?>? parameter, {
    Qualifier? qualifier,
  }) {
    var instance = _instances.values.firstWhereOrNull((instance) {
      final definition = instance.beanDefinition;
      return definition.canBind(primaryType, secondaryType) &&
          (qualifier == null || definition.qualifier == qualifier);
    });

    return instance?.get(defaultInstanceContext(parameter)) as S;
  }

  /// Removes the instance factories created for [definition] and disposes
  /// them, which runs the definition's onClose callbacks.
  void disposeDefinition(ProviderDefinition<Object?> definition) {
    // A factory is stored once per bound type; dispose it only once.
    final removed = <InstanceFactory<Object?>>{};
    _instances.removeWhere((_, factory) {
      final matches = factory.beanDefinition == definition;
      if (matches) removed.add(factory);
      return matches;
    });
    _creationOrder.removeWhere(removed.contains);
    for (final factory in removed) {
      factory.dispose();
    }
  }

  void createDefinition(ProviderDefinition<Object?> definition) {
    saveDefinition(definition, override: false);
  }
}
