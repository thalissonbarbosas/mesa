import 'package:flutter/material.dart';

import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/game_icon.dart';
import 'game_router.dart';

class SetupScreen extends StatefulWidget {
  final GameDef game;
  const SetupScreen({super.key, required this.game});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late int count;
  final List<TextEditingController> names = [];
  int? target;
  late int start;
  bool useTarget = false;
  bool _init = false;

  GameDef get g => widget.game;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final store = StoreScope.read(context);
    count = g.teams ? 2 : g.defaultPlayers.clamp(g.minPlayers, g.maxPlayers);
    final last = store.lastNames;
    for (var i = 0; i < g.maxPlayers; i++) {
      names.add(TextEditingController(text: _defaultName(i, last)));
    }
    target = g.targetByPlayers?[count] ?? g.target;
    useTarget = g.usesTarget;
    start = g.start;
  }

  String _defaultName(int i, List<String> last) {
    if (g.teams && i < 2) return i == 0 ? 'Nós' : 'Eles';
    if (i < last.length) return last[i];
    return 'Jogador ${i + 1}';
  }

  @override
  void dispose() {
    for (final c in names) {
      c.dispose();
    }
    super.dispose();
  }

  void _setCount(int c) {
    setState(() {
      count = c.clamp(g.minPlayers, g.maxPlayers);
      if (g.targetByPlayers != null) target = g.targetByPlayers![count] ?? target;
    });
  }

  Future<void> _customTarget() async {
    final v = await showNumberPad(context, title: 'Meta', initial: target, allowNegative: false);
    if (v != null && v > 0) setState(() => target = v);
  }

  Future<void> _customStart() async {
    final v = await showNumberPad(context, title: 'Valor inicial', initial: start, allowNegative: false);
    if (v != null && v > 0) setState(() => start = v);
  }

  void _go() {
    final store = StoreScope.read(context);
    final players = <String>[];
    for (var i = 0; i < count; i++) {
      final t = names[i].text.trim();
      players.add(t.isEmpty ? 'Jogador ${i + 1}' : t);
    }
    final s = store.create(g, players, g.usesTarget || useTarget ? target : null, start);
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => screenFor(s)));
  }

  @override
  Widget build(BuildContext context) {
    final freeTarget = !g.usesTarget && g.id.startsWith('livre');
    final teamsLabel = g.teams && g.maxPlayers == 2 ? 'Equipes' : (g.teams ? 'Jogadores ou duplas' : 'Jogadores');
    final targetOpts = <int>{...g.targetOptions, if (target != null) target!}.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: Text(g.name)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GameIcon(g.id, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(g.summary,
                            style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4)),
                      ),
                    ],
                  ),
                  if (g.note != null) ...[
                    const SizedBox(height: 8),
                    Text(g.note!, style: const TextStyle(fontSize: 14, color: AppColors.ink, height: 1.4)),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: Text(teamsLabel, style: labelStyle)),
                      if (g.minPlayers != g.maxPlayers) ...[
                        _round(Icons.remove_rounded, 'Menos', count > g.minPlayers ? () => _setCount(count - 1) : null),
                        SizedBox(
                          width: 44,
                          child: Text('$count', textAlign: TextAlign.center, style: numStyle(22)),
                        ),
                        _round(Icons.add_rounded, 'Mais', count < g.maxPlayers ? () => _setCount(count + 1) : null),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < count; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: names[i],
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: g.teams ? 'Equipe ${i + 1}' : 'Jogador ${i + 1}'),
                        onTap: () {
                          final c = names[i];
                          c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
                        },
                      ),
                    ),
                  if (g.usesTarget || freeTarget) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.winRule == WinRule.eliminatedOverLimit
                                ? 'Limite (quem passa sai)'
                                : (g.winRule == WinRule.lowestWhenTargetReached ? 'Fim quando alguém chegar a' : 'Meta'),
                            style: labelStyle,
                          ),
                        ),
                        if (freeTarget)
                          Switch(
                            value: useTarget,
                            onChanged: (v) => setState(() {
                              useTarget = v;
                              target ??= 100;
                            }),
                          ),
                      ],
                    ),
                    if (g.usesTarget || useTarget) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in targetOpts)
                            _option(formatInt(t), target == t, () => setState(() => target = t)),
                          _option('Outra', false, _customTarget),
                        ],
                      ),
                    ],
                  ],
                  if (g.engine == Engine.counter && g.startOptions.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('${g.counterLabel[0].toUpperCase()}${g.counterLabel.substring(1)} no início', style: labelStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final v in <int>{...g.startOptions, start}.toList()..sort())
                          _option(formatInt(v), start == v, () => setState(() => start = v)),
                        _option('Outro', false, _customStart),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                onPressed: _go,
                child: const Text('Começar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round(IconData icon, String label, VoidCallback? onTap) {
    return IconButton.outlined(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon),
      style: IconButton.styleFrom(minimumSize: const Size(44, 44), side: const BorderSide(color: AppColors.line)),
    );
  }

  Widget _option(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.card,
      side: const BorderSide(color: AppColors.line),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.onAccent : AppColors.ink,
        fontFeatures: tabular,
      ),
    );
  }
}
