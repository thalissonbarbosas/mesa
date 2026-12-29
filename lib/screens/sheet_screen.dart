import 'dart:math';

import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Layout B — Planilha: linhas = rodadas, colunas = jogadores, total fixo embaixo.
class SheetScreen extends StatefulWidget {
  final String sessionId;
  const SheetScreen({super.key, required this.sessionId});

  @override
  State<SheetScreen> createState() => _SheetScreenState();
}

class _SheetScreenState extends State<SheetScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Session? _find(BuildContext context) {
    for (final s in StoreScope.of(context).sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  Future<void> _editRound(Session s, {int? index}) async {
    final store = StoreScope.read(context);
    final g = gameById(s.gameId);
    final rounds = intMatrix(s.state['rounds']);
    final initial = index != null ? rounds[index] : List<int>.filled(s.players.length, 0);
    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RoundEntry(
        game: g,
        players: s.players,
        initial: initial,
        locked: index == null
            ? evaluate(g, sheetTotals(rounds, s.players.length), s.target, roundsPlayed: rounds.length).eliminated
            : const <int>{},
        title: index == null ? '${g.roundLabel} ${rounds.length + 1}' : '${g.roundLabel} ${index + 1}',
        canDelete: index != null,
      ),
    );
    if (result == null || !mounted) return;
    final before = evaluate(g, sheetTotals(rounds, s.players.length), s.target, roundsPlayed: rounds.length);
    final st = cloneState(s.state);
    final newRounds = intMatrix(st['rounds']);
    String log;
    if (result.isEmpty && index != null) {
      newRounds.removeAt(index);
      log = '${g.roundLabel} ${index + 1} apagada';
    } else if (index != null) {
      newRounds[index] = result;
      log = '${g.roundLabel} ${index + 1} corrigida: ${_fmtRound(s, result)}';
    } else {
      newRounds.add(result);
      log = '${g.roundLabel} ${newRounds.length}: ${_fmtRound(s, result)}';
    }
    st['rounds'] = newRounds;
    store.tap();
    store.update(s, st, logLine: log);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });

    final after = evaluate(g, sheetTotals(newRounds, s.players.length), s.target, roundsPlayed: newRounds.length);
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
        SnackBar(content: Text('${out.map((i) => s.players[i]).join(', ')} passou do limite e está fora')),
      );
    }
  }

  String _fmtRound(Session s, List<int> r) {
    final parts = <String>[];
    for (var i = 0; i < s.players.length && i < r.length; i++) {
      parts.add('${s.players[i]} ${formatInt(r[i])}');
    }
    return parts.join(', ');
  }

  Future<void> _end(Session s) async {
    final g = gameById(s.gameId);
    final rounds = intMatrix(s.state['rounds']);
    final totals = sheetTotals(rounds, s.players.length);
    final o = evaluate(g, totals, s.target, roundsPlayed: rounds.length, forceEnd: true);
    if (mounted) endAndLeave(context, s, winnersText(s, o.winners));
  }

  @override
  Widget build(BuildContext context) {
    final s = _find(context);
    if (s == null) return const Scaffold(body: Center(child: Text('Partida não encontrada')));
    final g = gameById(s.gameId);
    final rounds = intMatrix(s.state['rounds']);
    final n = s.players.length;
    final totals = sheetTotals(rounds, n);
    final o = evaluate(g, totals, s.target, roundsPlayed: rounds.length);

    final lower = g.lowerIsBetter;
    final alive = [for (var i = 0; i < n; i++) if (!o.eliminated.contains(i)) i];
    int? leader;
    if (rounds.isNotEmpty && alive.isNotEmpty) {
      var best = alive.first;
      var tie = false;
      for (final i in alive.skip(1)) {
        if (lower ? totals[i] < totals[best] : totals[i] > totals[best]) {
          best = i;
          tie = false;
        } else if (totals[i] == totals[best]) {
          tie = true;
        }
      }
      if (!tie) leader = best;
    }

    String? subtitle;
    if (s.target != null) {
      switch (g.winRule) {
        case WinRule.lowestWhenTargetReached:
          subtitle = 'Termina em ${formatInt(s.target!)} · menos é melhor';
          break;
        case WinRule.eliminatedOverLimit:
          subtitle = 'Passou de ${formatInt(s.target!)}, sai';
          break;
        default:
          subtitle = 'Meta: ${formatInt(s.target!)}';
      }
    } else if (g.fixedRounds != null) {
      subtitle = '${g.fixedRounds} rodadas';
    } else if (g.winRule == WinRule.lowestAtEnd) {
      subtitle = 'Menos pontos é melhor';
    }

    return KeepAwake(
      child: Scaffold(
        appBar: GameAppBar(session: s, subtitle: subtitle, onEnd: () => _end(s)),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(builder: (context, box) {
            const labelW = 40.0;
            const inset = 16.0;
            const pad = 16.0;
            final avail = box.maxWidth - pad * 2 - inset * 2 - labelW;
            final colW = max(64.0, avail / n);
            final tableW = inset * 2 + labelW + colW * n;
            final scrollH = tableW > box.maxWidth - pad * 2;

            Widget header = Row(
              children: [
                SizedBox(width: labelW, child: Text('#', style: labelStyle, maxLines: 1)),
                for (var i = 0; i < n; i++)
                  SizedBox(
                    width: colW,
                    child: Text(
                      s.players[i],
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle.copyWith(
                        color: o.eliminated.contains(i) ? AppColors.line : AppColors.muted,
                        decoration: o.eliminated.contains(i) ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
              ],
            );

            Widget rowsList = rounds.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
                    child: Text(
                      'Toque em "+ Nova ${g.roundLabel.toLowerCase()}" para anotar os pontos.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    itemCount: rounds.length,
                    itemBuilder: (_, r) => InkWell(
                      onTap: () => _editRound(s, index: r),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: inset),
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
                        child: Row(
                          children: [
                            SizedBox(
                              width: labelW,
                              child: Text('${r + 1}', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                            ),
                            for (var i = 0; i < n; i++)
                              SizedBox(
                                width: colW,
                                child: Text(
                                  i < rounds[r].length ? formatInt(rounds[r][i]) : '',
                                  textAlign: TextAlign.right,
                                  style: numStyle(20, weight: FontWeight.w600,
                                      color: (i < rounds[r].length && rounds[r][i] < 0) ? AppColors.accent : AppColors.ink),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );

            Widget table = SizedBox(
              width: scrollH ? tableW : box.maxWidth - pad * 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Material(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(radiusCard),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(padding: const EdgeInsets.fromLTRB(inset, 16, inset, 12), child: header),
                          const Divider(),
                          Expanded(child: rowsList),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _TotalsCard(
                    labelW: labelW,
                    colW: colW,
                    players: s.players,
                    totals: totals,
                    leader: leader,
                    eliminated: o.eliminated,
                    winners: o.over ? o.winners : const [],
                    target: s.target,
                    rule: g.winRule,
                  ),
                ],
              ),
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(pad, 4, pad, 12),
              child: Column(
                children: [
                  Expanded(
                    child: scrollH
                        ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
                        : table,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: o.over
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(60),
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.onAccent,
                            ),
                            onPressed: () async {
                              final ok = await confirm(context, 'Nova partida?',
                                  'Começa do zero com os mesmos jogadores. Dá para desfazer.',
                                  ok: 'Nova partida');
                              if (ok && context.mounted) StoreScope.read(context).restart(s);
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(winnersText(s, o.winners)),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                                  onPressed: () => _editRound(s),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text('Nova ${g.roundLabel.toLowerCase()}'),
                                ),
                              ),
                              // jogos sem meta: o fim é decidido pela mesa, então o botão fica à vista
                              if (s.target == null && g.fixedRounds == null && rounds.isNotEmpty) ...[
                                const SizedBox(width: 10),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(96, 60)),
                                  onPressed: () async {
                                    final ok = await confirm(context, 'Encerrar partida?',
                                        'O vencedor é quem tem ${g.lowerIsBetter ? 'menos' : 'mais'} pontos agora.',
                                        ok: 'Encerrar');
                                    if (ok) _end(s);
                                  },
                                  child: const Text('Encerrar'),
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final double labelW;
  final double colW;
  final List<String> players;
  final List<int> totals;
  final int? leader;
  final Set<int> eliminated;
  final List<int> winners;
  final int? target;
  final WinRule rule;

  const _TotalsCard({
    required this.labelW,
    required this.colW,
    required this.players,
    required this.totals,
    required this.leader,
    required this.eliminated,
    required this.winners,
    required this.target,
    required this.rule,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(radiusCard)),
      child: Row(
        children: [
          SizedBox(
            width: labelW,
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Total',
                style: TextStyle(color: AppColors.onAccentMuted, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          for (var i = 0; i < players.length; i++)
            SizedBox(
              width: colW,
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatInt(totals[i]),
                        style: numStyle(players.length <= 2 ? 44 : (players.length <= 4 ? 34 : 28),
                            color: eliminated.contains(i)
                                ? AppColors.onAccentOff
                                : (winners.contains(i) || leader == i)
                                    ? AppColors.highlight
                                    : AppColors.onAccent),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _caption(i),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.onAccentMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _caption(int i) {
    if (winners.contains(i)) return 'venceu';
    if (eliminated.contains(i)) return 'fora';
    if (target != null && rule == WinRule.reachTarget) {
      final left = target! - totals[i];
      return left > 0 ? 'faltam ${formatInt(left)}' : 'chegou';
    }
    if (target != null && rule == WinRule.eliminatedOverLimit) {
      final left = target! - totals[i];
      return 'sobra ${formatInt(left)}';
    }
    if (leader == i) return 'liderando';
    return '';
  }
}

/// Folha para anotar (ou corrigir) uma rodada.
class _RoundEntry extends StatefulWidget {
  final GameDef game;
  final List<String> players;
  final List<int> initial;
  final String title;
  final bool canDelete;
  final Set<int> locked;
  const _RoundEntry({
    required this.game,
    required this.players,
    required this.initial,
    this.locked = const {},
    required this.title,
    required this.canDelete,
  });

  @override
  State<_RoundEntry> createState() => _RoundEntryState();
}

class _RoundEntryState extends State<_RoundEntry> {
  late List<int> values;

  @override
  void initState() {
    super.initState();
    values = List<int>.generate(widget.players.length, (i) => i < widget.initial.length ? widget.initial[i] : 0);
  }

  Future<void> _edit(int i) async {
    final v = await showNumberPad(
      context,
      title: widget.players[i],
      subtitle: widget.title,
      initial: values[i],
      allowNegative: widget.game.allowNegative,
    );
    if (v != null) setState(() => values[i] = v);
  }

  Future<void> _helper(int i) async {
    final v = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _HelperSheet(game: widget.game, player: widget.players[i]),
    );
    if (v != null) setState(() => values[i] = v);
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  ),
                  if (widget.canDelete)
                    TextButton.icon(
                      onPressed: () async {
                        final ok = await confirm(context, 'Apagar rodada?', 'Os pontos desta rodada serão removidos.',
                            ok: 'Apagar');
                        if (ok && context.mounted) Navigator.pop(context, <int>[]);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.accent),
                      label: const Text('Apagar', style: TextStyle(color: AppColors.accent)),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Toque no número para digitar.', style: TextStyle(color: AppColors.muted, fontSize: 14)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.players.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => Material(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(widget.players[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                          ),
                          if (widget.locked.contains(i))
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                              child: Text('fora', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                            )
                          else ...[
                          if (g.helper != null)
                            IconButton(
                              tooltip: 'Calcular pontos',
                              onPressed: () => _helper(i),
                              icon: const Icon(Icons.calculate_outlined),
                            ),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _edit(i),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 110, minHeight: 52),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(
                                color: AppColors.soft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(formatInt(values[i]),
                                  style: numStyle(26, color: values[i] < 0 ? AppColors.accent : AppColors.ink)),
                            ),
                          ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.pop(context, values),
                child: const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calculadora de rodada (buraco, canastra, tranca...).
class _HelperSheet extends StatefulWidget {
  final GameDef game;
  final String player;
  const _HelperSheet({required this.game, required this.player});

  @override
  State<_HelperSheet> createState() => _HelperSheetState();
}

class _HelperSheetState extends State<_HelperSheet> {
  late List<int> amounts;

  List<HelperItem> get items => widget.game.helper!;

  @override
  void initState() {
    super.initState();
    amounts = List<int>.filled(items.length, 0);
  }

  int get total {
    var t = 0;
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final v = it.perUnit != null ? amounts[i] * it.perUnit! : amounts[i];
      t += it.negative ? -v : v;
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pontos de ${widget.player}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < items.length; i++) _row(i),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('Total da rodada', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  Text(formatInt(total), style: numStyle(32, color: total < 0 ? AppColors.accent : AppColors.ink)),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context, total),
                child: Text('Usar ${formatInt(total)}'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(int i) {
    final it = items[i];
    final suffix = it.perUnit != null && !it.toggle ? ' (${it.negative ? '−' : ''}${it.perUnit} cada)' : '';
    final valueText = it.perUnit != null && it.toggle
        ? '${it.negative ? '−' : '+'}${it.perUnit}'
        : '';
    Widget control;
    if (it.toggle) {
      control = Switch(
        value: amounts[i] > 0,
        onChanged: (v) => setState(() => amounts[i] = v ? 1 : 0),
      );
    } else if (it.perUnit != null) {
      control = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            tooltip: 'Menos',
            onPressed: amounts[i] > 0 ? () => setState(() => amounts[i]--) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(width: 36, child: Text('${amounts[i]}', textAlign: TextAlign.center, style: numStyle(20))),
          IconButton.outlined(
            tooltip: 'Mais',
            onPressed: () => setState(() => amounts[i]++),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      );
    } else {
      control = InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final v = await showNumberPad(context, title: it.label, initial: amounts[i], allowNegative: false);
          if (v != null) setState(() => amounts[i] = v.abs());
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 90, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerRight,
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(12)),
          child: Text('${it.negative ? '−' : ''}${formatInt(amounts[i])}', style: numStyle(20)),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Text('${it.label}$suffix${valueText.isEmpty ? '' : '  $valueText'}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ),
          control,
        ],
      ),
    );
  }
}
