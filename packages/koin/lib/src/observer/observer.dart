import '../../instance_factory.dart';
import '../scope/scope.dart';

import '../../koin.dart';

abstract class ScopeObserver {
  void onCreate(Scope scope);
  void onClose(Scope scope);
}

abstract class InstanceObserver {
  void onCreate(InstanceFactory<Object?> instanceFactory);
  void onDispose(InstanceFactory<Object?> instanceFactory);
  void onResolve(String type, String duration);
}

class LoggerObserver implements InstanceObserver {
  final Koin _koin;

  LoggerObserver(this._koin);

  @override
  void onDispose(InstanceFactory<Object?> instanceFactory) {
    // Check the level first: describing the definition is not free.
    if (!_koin.logger.isAt(Level.debug)) return;
    _koin.logger.debug(
      '| dispose instance for ${instanceFactory.beanDefinition}',
    );
  }

  @override
  void onResolve(String type, String duration) {
    _koin.logger.debug("+- get '${type.toString()} in $duration ms'");
  }

  @override
  void onCreate(InstanceFactory<Object?> instanceFactory) {
    // Called on every instance creation: check the level before building the
    // message.
    if (!_koin.logger.isAt(Level.debug)) return;
    _koin.logger.debug(
      '| create instance for ${instanceFactory.beanDefinition}',
    );
  }
}
