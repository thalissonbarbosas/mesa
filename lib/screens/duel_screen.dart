import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Layout C — Duelo: tela dividida face a face (truco, sueca...).
class DuelScreen extends StatefulWidget {
  final String sessionId;
  const DuelScreen({super.key, required this.sessionId});

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  Session? _find(BuildContext context) {
    for (final s in StoreScope.of(context).sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  Future<void> _add(Session s, int team, int delta, String why) async {
    final store = StoreScope.read(context);
    final st = cloneState(s.state);
    final scores = intList(st['scores']);
    final wins = intList(st['wins']);
    final t = s.target;
    if (t != null && scores.any((v) => v >= t) && delta > 0) {
      // partida já acabou: avisa em vez de ignorar o toque
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Partida encerrada. Toque em "Nova partida" para continuar.')));
      return;
    }
    final old = scores[team];
    var v = old + delta;
    if (v < 0) v = 0;
    if (t != null && v > t) v = t;
    if (v == old) return;
    scores[team] = v;
    final won = t != null && v >= t;
    if (won) wins[team] += 1;
    // corrigiu o ponto da vitória: devolve a partida ganha
    if (t != null && old >= t && v < t && wins[team] > 0) wins[team] -= 1;
    st['scores'] = scores;
    st['wins'] = wins;
    store.tap();
    final sign = delta > 0 ? '+$delta' : '−${delta.abs()}';
    store.reopen(s);
    store.update(s, st, logLine: '${s.players[team]} $sign${why.isEmpty ? '' : ' ($why)'}  →  ${scores[0]} × ${scores[1]}');
    if (won && mounted) {
      final text = winnersText(s, [team]);
      final again = await showWinner(context, text, again: 'Nova partida');
      if (again) _newMatch(s);
    }
  }

  void _newMatch(Session s) {
    final store = StoreScope.read(context);
    final st = cloneState(s.state);
    st['scores'] = List<int>.filled(s.players.length, 0);
    store.update(s, st, logLine: 'Nova partida');
    store.reopen(s);
  }

  Future<void> _end(Session s) async {
    final st = s.state;
    final wins = intList(st['wins']);
    final scores = intList(st['scores']);
    final useWins = wins.any((w) => w > 0);
    final totals = useWins ? wins : scores;
    final o = evaluate(gameById(s.gameId), totals, null, forceEnd: true);
    final text = winnersText(s, o.winners);
    if (mounted) endAndLeave(context, s, '$text (${totals[0]} × ${totals[1]}${useWins ? ' partidas' : ''})');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = _find(context);
    if (s == null) return const Scaffold(body: Center(child: Text('Partida não encontrada')));
    final g = gameById(s.gameId);
    final scores = intList(s.state['scores']);
    final wins = intList(s.state['wins']);

    Widget half(int i, bool flipped) {
      final w = _TeamHalf(
        name: s.players[i],
        score: scores[i],
        wins: wins[i],
        game: g,
        target: s.target,
        onMinus: () => _add(s, i, -g.steps.first, ''),
        onPlus: () => _add(s, i, g.steps.first, ''),
        onQuick: (b) => _add(s, i, b.value, b.label),
        onPad: () async {
          final v = await showNumberPad(
            context,
            title: s.players[i],
            subtitle: 'Quantos pontos somar ou tirar?',
            addSubtract: true,
          );
          if (v != null && v != 0) await _add(s, i, v, '');
        },
      );
      return Expanded(child: flipped ? RotatedBox(quarterTurns: 2, child: w) : w);
    }

    return KeepAwake(
      child: Scaffold(
        appBar: GameAppBar(
          session: s,
          subtitle: s.target != null ? 'Até ${s.target}' : null,
          onEnd: () => _end(s),
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              children: [
                half(1, store.faceToFace),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (g.note != null)
                        Flexible(
                          child: Text(g.note!,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirm(context, 'Nova partida?', 'Zera os pontos e mantém o número de partidas ganhas.',
                              ok: 'Nova partida');
                          if (ok) _newMatch(s);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Nova partida'),
                      ),
                    ],
                  ),
                ),
                half(0, false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamHalf extends StatelessWidget {
  final String name;
  final int score;
  final int wins;
  final GameDef game;
  final int? target;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<QuickButton> onQuick;
  final VoidCallback onPad;

  const _TeamHalf({
    required this.name,
    required this.score,
    required this.wins,
    required this.game,
    required this.target,
    required this.onMinus,
    required this.onPlus,
    required this.onQuick,
    required this.onPad,
  });

  @override
  Widget build(BuildContext context) {
    final step = game.steps.first;
    final special = game.specialHandAt != null && score == game.specialHandAt;
    final winner = target != null && score >= target!;
    final bg = winner ? AppColors.accent : AppColors.card;
    final fg = winner ? AppColors.onAccent : AppColors.ink;
    final sub = winner ? AppColors.onAccent : AppColors.muted;
    String? caption;
    if (game.malasBuenas && target == 30) {
      caption = malasBuenas(score, target!);
    } else if (target != null) {
      caption = 'de $target';
    }

    return Ink(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: fg)),
              ),
              if (special)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(8)),
                  child: Text(game.specialHandLabel ?? '',
                      style: const TextStyle(color: AppColors.onAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              Text('partidas: $wins', style: TextStyle(fontSize: 13, color: sub, fontFeatures: tabular)),
            ],
          ),
          Expanded(
            child: Row(
              children: [
                _circle(context, '−', 'Tirar $step', onMinus, winner: winner),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Digitar pontos para $name',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onPad,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('$score', style: numStyle(112, color: fg)),
                            ),
                          ),
                          if (caption != null)
                            Text(caption, style: TextStyle(fontSize: 14, color: sub, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ),
                _circle(context, step == 1 ? '+' : '+$step', 'Somar $step', onPlus, winner: winner, filled: !winner),
              ],
            ),
          ),
          if (game.quickButtons.isNotEmpty)
            Row(
              children: [
                for (var k = 0; k < game.quickButtons.length; k++) ...[
                  if (k > 0) const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: winner ? AppColors.onAccent.withValues(alpha: 0.18) : AppColors.soft,
                          foregroundColor: winner ? fg : AppColors.accent,
                          minimumSize: const Size(0, 50),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () => onQuick(game.quickButtons[k]),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(game.quickButtons[k].label),
                              if (!game.quickButtons[k].label.startsWith('+'))
                                Text('+${game.quickButtons[k].value}',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: sub)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _circle(BuildContext context, String text, String label, VoidCallback onTap,
      {bool filled = false, required bool winner}) {
    final bg = filled ? AppColors.accent : (winner ? Colors.transparent : AppColors.soft);
    final fg = filled || winner ? AppColors.onAccent : AppColors.accent;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bg,
        shape: CircleBorder(side: winner ? BorderSide(color: fg, width: 2) : BorderSide.none),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(
              child: Text(text, style: TextStyle(fontSize: text.length > 2 ? 18 : 28, fontWeight: FontWeight.w600, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}
