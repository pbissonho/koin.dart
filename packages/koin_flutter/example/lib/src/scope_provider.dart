import 'package:flutter/material.dart';
import 'package:koin/koin.dart';
import 'package:koin_flutter/koin_flutter.dart';

class MyClass {
  MyClass(this.value);
  final int value;
}

final scopeProviderModule =
    Module()..scopeOne<MyClass, FirstPage>((scope) => MyClass(10));

class FirstPage extends StatefulWidget {
  const FirstPage({super.key});

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> with ScopeStateMixin {
  @override
  Widget build(BuildContext context) {
    final bloc = currentScope.get<MyClass>();
    return Scaffold(
      appBar: AppBar(title: Text("Home Page")),
      body: Column(
        children: [
          Center(child: Text(bloc.value.toString())),
          TextButton(
            style: TextButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (BuildContext context) {
                    return ScopeProvider(
                      scope: currentScope,
                      child: SecondPage(),
                    );
                  },
                ),
              );
            },
            child: Text("Push Second Page"),
          ),
        ],
      ),
    );
  }
}

class SecondPage extends StatelessWidget {
  const SecondPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.scope.get<MyClass>();
    return Scaffold(
      body: Center(child: Text(bloc.value.toString())),
      appBar: AppBar(title: Text("Second Page")),
    );
  }
}
