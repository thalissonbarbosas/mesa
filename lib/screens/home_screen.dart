import 'package:flutter/material.dart';

import '../scope.dart';
import '../widgets/nav_bar.dart';
import 'matches_tab.dart';
import 'picker_screen.dart';
import 'settings_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _items = [
    NavItem('Partidas', Icons.scoreboard_outlined, Icons.scoreboard),
    NavItem('Ajustes', Icons.tune_outlined, Icons.tune),
  ];

  int _index = 0;
  bool _finished = false;

  void _select(int i) {
    StoreScope.read(context).tap();
    setState(() => _index = i);
  }

  void _showFinished(bool finished) {
    StoreScope.read(context).tap();
    setState(() => _finished = finished);
  }

  void _showActive() => setState(() {
        _index = 0;
        _finished = false;
      });

  void _newGame() {
    _showActive();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PickerScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0 && !_finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showActive();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            sizing: StackFit.expand,
            children: [
              MatchesTab(finished: _finished, onFinishedChanged: _showFinished),
              const SettingsTab(),
            ],
          ),
        ),
        bottomNavigationBar: MesaNavBar(
          items: _items,
          index: _index,
          onSelect: _select,
          onNewGame: _newGame,
        ),
      ),
    );
  }
}
