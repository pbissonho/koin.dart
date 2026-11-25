import '../definition/parameter.dart';
import '../internal/exceptions.dart';
import 'package:collection/collection.dart';

import '../scope/scope.dart';

import '../koin_dart.dart';
import '../definition/provider_definition.dart';
import '../instance/instance_factory.dart';
import '../instance/instance_context.dart';
import '../instance/single_instance_factory.dart';
import '../instance/factory_instance_factory.dart';
import '../logger.dart';

// Creates and manages instance factorys.
class InstanceRegistry {
  final Koin koin;
  final Scope _scope;

  final _instances = <String, InstanceFactory<Object?>>{};

  InstanceRegistry(this.koin, this._scope);

  void create(Set<ProviderDefinition<Object?>> definitions) {
    for (var definition in definitions) {
      if (_scope.scopeDefinition.isRoot) {
        koin.logger.isAtdebug('- $definition', Level.debug);
      } else {
        koin.logger.isAtdebug('scope -> $definition', Level.debug);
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
      indexKey(definition.primaryType, definition.qualifier),
      instanceFactory,
      override: defOverride,
    );

    for (var secondary in definition.secondaryTypes) {
      if (defOverride) {
        saveInstance(
          indexKey(secondary, definition.qualifier),
          instanceFactory,
          override: defOverride,
        );
      } else {
        saveInstanceIfPossible(
          indexKey(secondary, definition.qualifier),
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
        instance = SingleInstanceFactory(koin, definition);
        break;
      case Kind.factory:
        instance = FactoryInstanceFactory(koin, definition);
        break;
    }

    return instance;
  }

  void saveInstance(
    String key,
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

  void saveInstanceIfPossible(String key, InstanceFactory<Object?> factory) {
    if (!_instances.containsKey(key)) {
      _instances[key] = factory;
    }
  }

  T? resolveInstance<T>(String indexKey, Parameter<Object?>? parameter) {
    // TODO
    // Validar
    var instance = _instances[indexKey]?.get(defaultInstanceContext(parameter));
    return instance != null ? instance as T : null;
  }

  InstanceContext defaultInstanceContext(Parameter<Object?>? parameter) {
    return InstanceContext(koin: koin, scope: _scope, parameter: parameter);
  }

  void close() {
    for (var it in _instances.values) {
      it.dispose();
    }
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

  S bind<S>(
    Type primaryType,
    Type secondaryType,
    Parameter<Object?>? parameter,
  ) {
    var instance = _instances.values.firstWhereOrNull((instance) {
      final canBind = instance.beanDefinition.canBind(
        primaryType,
        secondaryType,
      );
      return canBind;
    });

    return instance?.get(defaultInstanceContext(parameter)) as S;
  }

  void disposeDefinition(ProviderDefinition<Object?> definition) {
    _instances.removeWhere((_, it) => it.beanDefinition == definition);
  }

  void createDefinition(ProviderDefinition<Object?> definition) {
    saveDefinition(definition, override: false);
  }
}
