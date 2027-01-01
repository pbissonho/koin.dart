import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:koin/koin.dart';
import 'package:koin_flutter/koin_flutter.dart';
import 'package:koin_bloc/koin_bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit(super.initial);

  void increment() => emit(state + 1);
}

/// Define a koin module with a scope for `SimpleCounterPage`.
/// Here, the `SimpleCounterPage` scope is being defined, which contains a provider for `CounterCubit`.
final simpleModule =
    Module()
      ..scopeOneBloc<CounterCubit, SimpleCounterPage>((_) => CounterCubit(0));

class SimpleCounterPage extends StatefulWidget {
  // Not const on purpose: the scope belongs to the widget instance.
  // ignore: prefer_const_constructors_in_immutables
  SimpleCounterPage({super.key});

  @override
  State<SimpleCounterPage> createState() => _SimpleCounterPageState();
}

/// Using `ScopeStateMixin` to automatically close the scope when `SimpleCounterPage` is removed from the tree.
class _SimpleCounterPageState extends State<SimpleCounterPage>
    with ScopeStateMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          children: <Widget>[
            BlocBuilder<CounterCubit, int>(
              // Get the Counter of the scope instantiated for the SimpleCounterPage.
              bloc: currentScope.get<CounterCubit>(),
              builder: (BuildContext context, state) => Text(state.toString()),
            ),
          ],
        ),
      ),
    );
  }
}
