import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Layout A — Placas: um cartão grande por jogador (vida, níveis, fichas, meta).
class CounterScreen extends StatefulWidget {
  final String sessionId;
  const CounterScreen({super.key, required this.sessionId});

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState extends State<CounterScreen> {
  Session? _find(BuildContext context) {
    for (final s in StoreScope.of(context).sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  List<int> _effective(GameDef g, List<int> values, List<int> secondary) {
    final sec = g.secondary;
    final out = List<int>.from(values);
    if (sec?.loseAt != null) {
      for (var i = 0; i < out.length; i++) {
        if (secondary[i] >= sec!.loseAt!) out[i] = 0;
      }
    }
    return out;
  }

  Future<void> _change(Session s, int player, int delta, {bool secondary = false}) async {
    if (delta == 0) return;
    final store = StoreScope.read(context);
    final g = gameById(s.gameId);
    final st = cloneState(s.state);
    final values = intList(st['values']);
    final sec = intList(st['secondary']);
    final before = evaluate(g, _effective(g, values, sec), s.target);
    String what;
    if (secondary) {
      sec[player] = sec[player] + delta;
      if (g.secondary?.sumWithPrimary != true && sec[player] < 0) sec[player] = 0;
      what = g.secondary!.label;
    } else {
      values[player] = values[player] + delta;
      if (g.winRule == WinRule.reachTarget && g.start >= 1 && values[player] < 1 && g.counterLabel == 'nível') {
        values[player] = 1;
      }
      what = g.counterLabel;
    }
    st['values'] = values;
    st['secondary'] = sec;
    store.tap();
    final sign = delta > 0 ? '+${formatInt(delta)}' : formatInt(delta);
    store.update(s, st,
        logLine: '${s.players[player]} $sign $what  →  ${formatInt(secondary ? sec[player] : values[player])}');
    final after = evaluate(g, _effective(g, values, sec), s.target);
    if (after.over) {
      store.finish(s, winnersText(s, after.winners));
    } else {
      store.reopen(s);
    }
    if (after.over && !before.over && mounted) {
      final again = await showWinner(context, winnersText(s, after.winners));
      if (again) store.restart(s);
    } else if (after.eliminated.length > before.eliminated.length && mounted) {
      final out = after.eliminated.difference(before.eliminated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${out.map((i) => s.players[i]).join(', ')} está fora')),
      );
    }
  }

  Future<void> _pad(Session s, int player) async {
    final g = gameById(s.gameId);
    final v = await showNumberPad(
      context,
      title: s.players[player],
      subtitle: 'Quanto somar ou tirar de ${g.counterLabel}?',
      chips: g.steps.length > 1 || g.steps.first != 1 ? g.steps : const [],
      addSubtract: true,
    );
    if (v != null && v != 0) await _change(s, player, v);
  }

  Future<void> _end(Session s) async {
    final g = gameById(s.gameId);
    final values = intList(s.state['values']);
    final sec = intList(s.state['secondary']);
    final o = evaluate(g, _effective(g, values, sec), s.target, forceEnd: true);
    if (mounted) endAndLeave(context, s, winnersText(s, o.winners));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = _find(context);
    if (s == null) return const Scaffold(body: Center(child: Text('Partida não encontrada')));
    final g = gameById(s.gameId);
    final values = intList(s.state['values']);
    final sec = intList(s.state['secondary']);
    final o = evaluate(g, _effective(g, values, sec), s.target);
    final n = s.players.length;

    int? leader;
    if (g.winRule == WinRule.reachTarget || g.winRule == WinRule.highestAtEnd) {
      var best = -1 << 31;
      var count = 0;
      for (var i = 0; i < n; i++) {
        if (values[i] > best) {
          best = values[i];
          leader = i;
          count = 1;
        } else if (values[i] == best) {
          count++;
        }
      }
      if (count > 1) leader = null;
    }

    Widget card(int i, {bool big = false}) => Material(
        // cada cartão tem seu próprio Material: o Ink não vaza ao rolar a grade
        type: MaterialType.transparency,
        child: _PlayerCard(
          name: s.players[i],
          value: values[i],
          secondary: sec[i],
          game: g,
          target: s.target,
          big: big,
          roomy: n <= 4,
          out: o.eliminated.contains(i),
          winner: o.over && o.winners.contains(i),
          leading: leader == i && !o.over,
          onMinus: () => _change(s, i, -g.steps.first),
          onPlus: () => _change(s, i, g.steps.first),
          onStep: (d) => _change(s, i, d),
          onPad: () => _pad(s, i),
          onSecondary: (d) => _change(s, i, d, secondary: true),
        ),
      );

    Widget body;
    if (n <= 2) {
      body = Column(
        children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Expanded(
              child: (n == 2 && i == 0 && store.faceToFace)
                  ? RotatedBox(quarterTurns: 2, child: card(i, big: true))
                  : card(i, big: true),
            ),
          ],
        ],
      );
    } else if (n <= 6) {
      final rows = (n / 2).ceil();
      body = Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) const SizedBox(height: 10),
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < 2; c++) ...[
                    if (c > 0) const SizedBox(width: 10),
                    Expanded(
                      child: r * 2 + c >= n
                          ? const SizedBox()
                          : (store.faceToFace && r < rows ~/ 2)
                              ? RotatedBox(quarterTurns: 2, child: card(r * 2 + c))
                              : card(r * 2 + c),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    } else {
      body = GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 230,
        ),
        itemCount: n,
        itemBuilder: (_, i) => card(i),
      );
    }

    String? subtitle;
    if (s.target != null) {
      subtitle = g.winRule == WinRule.eliminatedOverLimit ? 'Limite: ${formatInt(s.target!)}' : 'Meta: ${formatInt(s.target!)}';
    } else if (g.winRule == WinRule.lastStanding) {
      subtitle = 'Quem zera sai';
    } else if (g.winRule == WinRule.firstToZero) {
      subtitle = 'Ganha quem zerar primeiro';
    }

    return KeepAwake(
      child: Scaffold(
        appBar: GameAppBar(session: s, subtitle: subtitle, onEnd: () => _end(s)),
        body: SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: body),
        ),
      ),
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final String name;
  final int value;
  final int secondary;
  final GameDef game;
  final int? target;
  final bool big;
  final bool roomy;
  final bool out;
  final bool winner;
  final bool leading;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<int> onStep;
  final VoidCallback onPad;
  final ValueChanged<int> onSecondary;

  const _PlayerCard({
    required this.name,
    required this.value,
    required this.secondary,
    required this.game,
    required this.target,
    required this.big,
    required this.roomy,
    required this.out,
    required this.winner,
    required this.leading,
    required this.onMinus,
    required this.onPlus,
    required this.onStep,
    required this.onPad,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final step = game.steps.first;
    final bg = winner ? AppColors.accent : (out ? AppColors.soft : AppColors.card);
    final fg = winner ? AppColors.onAccent : (out ? AppColors.muted : AppColors.ink);
    final sub = winner ? AppColors.onAccent : AppColors.muted;
    final secDef = game.secondary;

    String? tag;
    if (winner) {
      tag = 'venceu';
    } else if (out) {
      tag = 'fora';
    } else if (leading) {
      tag = 'liderando';
    }

    return Ink(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: leading ? AppColors.accent : bg, width: 2),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: big ? 20 : 16, fontWeight: FontWeight.w600, color: fg)),
              ),
              if (tag != null)
                Text(tag, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sub)),
            ],
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Digitar valor para $name',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onPad,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(formatInt(value), style: numStyle(big ? 104 : 72, color: fg)),
                      ),
                    ),
                    Text(
                      (!roomy && secDef != null && secDef.sumWithPrimary)
                          ? '${game.counterLabel} · ${secDef.sumLabel ?? 'total'} ${formatInt(value + secondary)}'
                          : game.counterLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: sub, fontWeight: FontWeight.w500),
                    ),
                    if (roomy && secDef != null && secDef.sumWithPrimary)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: winner ? AppColors.onAccent.withValues(alpha: 0.2) : AppColors.soft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${secDef.sumLabel ?? 'total'} ${formatInt(value + secondary)}',
                          style: TextStyle(fontSize: big ? 20 : 16, fontWeight: FontWeight.w600, color: fg, fontFeatures: tabular),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (secDef != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  _small('−', 'Tirar ${secDef.label}', () => onSecondary(-1), fg),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${secDef.label}\n${formatInt(secondary)}${secDef.loseAt != null ? '/${secDef.loseAt}' : ''}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg, fontFeatures: tabular),
                      ),
                    ),
                  ),
                  _small('+', 'Somar ${secDef.label}', () => onSecondary(1), fg),
                ],
              ),
            ),
          if (big && game.steps.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (final d in game.steps.skip(1)) ...[
                    Expanded(child: _chip('−${formatInt(d)}', () => onStep(-d), fg)),
                    const SizedBox(width: 6),
                  ],
                  for (final d in game.steps.skip(1)) ...[
                    const SizedBox(width: 6),
                    Expanded(child: _chip('+${formatInt(d)}', () => onStep(d), fg)),
                  ],
                ],
              ),
            ),
          Row(
            children: [
              Expanded(child: _btn(step == 1 ? '−' : '−${formatInt(step)}', 'Tirar', onMinus, false)),
              const SizedBox(width: 8),
              Expanded(child: _btn(step == 1 ? '+' : '+${formatInt(step)}', 'Somar', onPlus, true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(String text, String label, VoidCallback onTap, bool primary) {
    final bg = primary ? (winner ? AppColors.onAccent : AppColors.accent) : AppColors.soft;
    final fg = primary ? (winner ? AppColors.accent : AppColors.onAccent) : AppColors.accent;
    return Semantics(
      button: true,
      label: '$label $name',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: big ? 60 : 50,
            child: Center(
              child: Text(text,
                  style: TextStyle(fontSize: text.length > 2 ? 18 : 28, fontWeight: FontWeight.w600, color: fg)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, VoidCallback onTap, Color fg) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: EdgeInsets.zero,
        foregroundColor: fg,
        side: BorderSide(color: winner ? AppColors.onAccent : AppColors.line),
      ),
      onPressed: onTap,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
    );
  }

  Widget _small(String text, String label, VoidCallback onTap, Color fg) {
    return SizedBox(
      width: 44,
      height: 44,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          foregroundColor: fg,
          side: BorderSide(color: winner ? AppColors.onAccent : AppColors.line),
        ),
        onPressed: onTap,
        child: Semantics(label: label, child: Text(text, style: const TextStyle(fontSize: 20))),
      ),
    );
  }
}
