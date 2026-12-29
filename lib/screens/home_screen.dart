import 'package:flutter/material.dart';

import '../scope.dart';
import '../widgets/nav_bar.dart';
import 'finished_tab.dart';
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
    NavItem('Terminadas', Icons.emoji_events_outlined, Icons.emoji_events),
    NavItem('Ajustes', Icons.tune_outlined, Icons.tune),
  ];

  int _index = 0;

  void _select(int i) {
    StoreScope.read(context).tap();
    setState(() => _index = i);
  }

  void _newGame() {
    setState(() => _index = 0);
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PickerScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            sizing: StackFit.expand,
            children: const [MatchesTab(), FinishedTab(), SettingsTab()],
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
