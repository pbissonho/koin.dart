import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/koin.dart';
import 'package:koin_flutter/koin_flutter.dart';

abstract class Named {
  int get id;
}

class NamedImpl implements Named {
  NamedImpl(this.id);

  @override
  final int id;
}

void main() {
  tearDown(stopKoin);

  test('bind uses the qualifier', () {
    startKoin((app) {
      app.module(
        Module()
          ..single((s) => NamedImpl(1), qualifier: named('one')).bind<Named>()
          ..single((s) => NamedImpl(2), qualifier: named('two')).bind<Named>(),
      );
    });
    const widget = SizedBox();

    expect(widget.bind<Named, NamedImpl>(named('one')).id, 1);
    expect(widget.bind<Named, NamedImpl>(named('two')).id, 2);
  });

  test('bindWithParam uses the qualifier', () {
    startKoin((app) {
      app.module(
        Module()
          ..factoryWithParam<NamedImpl, int>(
            (s, id) => NamedImpl(id),
            qualifier: named('plain'),
          ).bind<Named>()
          ..factoryWithParam<NamedImpl, int>(
            (s, id) => NamedImpl(-id),
            qualifier: named('negative'),
          ).bind<Named>(),
      );
    });
    const widget = SizedBox();

    Named get(String name) =>
        widget.bindWithParam<Named, NamedImpl, int>(5, qualifier: named(name));
    expect(get('plain').id, 5);
    expect(get('negative').id, -5);
  });
}
