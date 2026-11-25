import 'package:koin/koin.dart';
import 'package:koin/src/instance/instance_factory.dart';
import 'package:test/test.dart';
import 'package:collection/collection.dart';
import 'package:koin/internals.dart';

extension KoinApplicationEx<T> on KoinApplication {
  void expectDefinitionsCount(int count) {
    expect(koin.scopeRegistry.size(), count);
  }

  ProviderDefinition? getBeanDefinition(Type type) {
    return koin.scopeRegistry.rootScope.scopeDefinition.definitions
        .firstWhereOrNull((it) => it.primaryType == type);
  }

  InstanceFactory? getInstanceFactory(Type type) {
    return koin.scopeRegistry.rootScope
        .getAllInstanceFactory()
        .firstWhereOrNull((it) => it.beanDefinition.primaryType == type);
  }
}

extension ScopeEx<T> on Scope {
  ProviderDefinition? getBeanDefinition(Type type) {
    return scopeDefinition.definitions.firstWhereOrNull(
      (it) => it.primaryType == type,
    );
  }

  InstanceFactory? getInstanceFactory(Type type) {
    return getAllInstanceFactory().firstWhereOrNull(
      (it) => it.beanDefinition.primaryType == type,
    );
  }
}
