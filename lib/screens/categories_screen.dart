import 'dart:math';

import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Planilha de categorias (Yahtzee, 7 Wonders, Wingspan, Ticket to Ride...).
class CategoriesScreen extends StatefulWidget {
  final String sessionId;
  const CategoriesScreen({super.key, required this.sessionId});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  // A coluna de nomes das categorias fica fixa; ela acompanha a rolagem vertical das casas.
  final _cellsV = ScrollController();
  final _labelsV = ScrollController();

  @override
  void initState() {
    super.initState();
    _cellsV.addListener(() {
      if (_labelsV.hasClients && _labelsV.offset != _cellsV.offset) {
        _labelsV.jumpTo(_cellsV.offset.clamp(0.0, _labelsV.position.maxScrollExtent));
      }
    });
  }

  @override
  void dispose() {
    _cellsV.dispose();
    _labelsV.dispose();
    super.dispose();
  }

  Session? _find(BuildContext context) {
    for (final s in StoreScope.of(context).sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  Future<void> _edit(Session s, int row, int player) async {
    final store = StoreScope.read(context);
    final g = gameById(s.gameId);
    final cat = g.categories[row];
    final cells = nullableMatrix(s.state['cells']);
    final v = await showNumberPad(
      context,
      title: cat.name,
      subtitle: s.players[player],
      initial: cat.subtracts ? cells[row][player]?.abs() : cells[row][player],
      allowNegative: cat.allowNegative && !cat.subtracts,
      chips: cat.chips,
    );
    if (v == null || !mounted) return;
    final value = cat.subtracts ? -v.abs() : v;
    final wasFilled = cells.every((r) => r.every((c) => c != null));
    final st = cloneState(s.state);
    final m = nullableMatrix(st['cells']);
    m[row][player] = value;
    st['cells'] = m;
    store.tap();
    store.update(s, st, logLine: '${s.players[player]} · ${cat.name}: ${formatInt(value)}');

    final filled = m.every((r) => r.every((c) => c != null));
    if (filled) {
      final o = evaluate(g, categoryTotals(g, m, s.players.length), null, forceEnd: true);
      final text = winnersText(s, o.winners);
      store.finish(s, text);
      if (!wasFilled && mounted) {
        final again = await showWinner(context, text);
        if (again) store.restart(s);
      }
    } else {
      store.reopen(s);
    }
  }

  Future<void> _clear(Session s, int row, int player) async {
    final store = StoreScope.read(context);
    final st = cloneState(s.state);
    final m = nullableMatrix(st['cells']);
    if (m[row][player] == null) return;
    m[row][player] = null;
    st['cells'] = m;
    store.update(s, st, logLine: '${s.players[player]} · ${gameById(s.gameId).categories[row].name}: apagado');
    store.reopen(s); // uma casa vazia significa que a planilha não está completa
  }

  Future<void> _end(Session s) async {
    final g = gameById(s.gameId);
    final totals = categoryTotals(g, nullableMatrix(s.state['cells']), s.players.length);
    final o = evaluate(g, totals, null, forceEnd: true);
    if (mounted) endAndLeave(context, s, winnersText(s, o.winners));
  }

  @override
  Widget build(BuildContext context) {
    final s = _find(context);
    if (s == null) return const Scaffold(body: Center(child: Text('Partida não encontrada')));
    final g = gameById(s.gameId);
    final cells = nullableMatrix(s.state['cells']);
    final n = s.players.length;
    final totals = categoryTotals(g, cells, n);
    final best = totals.isEmpty ? 0 : totals.reduce(max);
    final anyFilled = cells.any((r) => r.any((c) => c != null));

    return KeepAwake(
      child: Scaffold(
        appBar: GameAppBar(session: s, subtitle: 'Toque para anotar · segure para apagar', onEnd: () => _end(s)),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(builder: (context, box) {
            const pad = 12.0;
            const labelW = 108.0;
            const rowH = 50.0;
            const bonusH = 36.0;
            const headerH = 28.0;
            const totalH = 64.0;
            final avail = box.maxWidth - pad * 2 - labelW;
            final colW = max(64.0, avail / n);
            final cellsW = max(colW * n, avail);
            final bonusAfter = g.upperBonus == null ? -1 : g.upperBonus!.firstRows - 1;

            Widget cellBox(int r, int i) {
              final v = cells[r][i];
              return SizedBox(
                width: colW,
                height: rowH,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Material(
                    color: v == null ? AppColors.card : AppColors.soft,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _edit(s, r, i),
                      onLongPress: () => _clear(s, r, i),
                      child: Center(
                        child: Text(
                          v == null ? '' : formatInt(v),
                          style: numStyle(19, weight: FontWeight.w600, color: (v ?? 0) < 0 ? AppColors.accent : AppColors.ink),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            // coluna fixa: nomes das categorias
            final labels = <Widget>[
              for (var r = 0; r < g.categories.length; r++) ...[
                SizedBox(
                  height: rowH,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(g.categories[r].name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.15)),
                  ),
                ),
                if (r == bonusAfter)
                  SizedBox(
                    height: bonusH,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Bônus (${g.upperBonus!.threshold}+)',
                          style: const TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ];

            // casas (rolam na horizontal junto com os nomes dos jogadores e os totais)
            final cellRows = <Widget>[
              for (var r = 0; r < g.categories.length; r++) ...[
                Row(children: [for (var i = 0; i < n; i++) cellBox(r, i)]),
                if (r == bonusAfter)
                  SizedBox(
                    height: bonusH,
                    child: Row(
                      children: [
                        for (var i = 0; i < n; i++)
                          SizedBox(
                            width: colW,
                            child: Text(
                              _bonusText(g, cells, i),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: AppColors.muted, fontFeatures: tabular),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ];

            return Padding(
              padding: const EdgeInsets.fromLTRB(pad, 4, pad, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: labelW,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: headerH),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _labelsV,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: labels),
                          ),
                        ),
                        Container(
                          height: totalH,
                          padding: const EdgeInsets.only(left: 14),
                          alignment: Alignment.centerLeft,
                          decoration: const BoxDecoration(
                            color: AppColors.ink,
                            borderRadius: BorderRadius.horizontal(left: Radius.circular(20)),
                          ),
                          child: const Text('Total',
                              style: TextStyle(color: Color(0xFFCFCFCA), fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: cellsW,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: headerH,
                              child: Row(
                                children: [
                                  for (var i = 0; i < n; i++)
                                    SizedBox(
                                      width: colW,
                                      child: Text(s.players[i].toUpperCase(),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: labelStyle),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _cellsV,
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: cellRows),
                              ),
                            ),
                            Container(
                              height: totalH,
                              width: cellsW,
                              decoration: const BoxDecoration(
                                color: AppColors.ink,
                                borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
                              ),
                              child: Row(
                                children: [
                                  for (var i = 0; i < n; i++)
                                    SizedBox(
                                      width: colW,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          formatInt(totals[i]),
                                          style: numStyle(28,
                                              color: anyFilled && totals[i] == best
                                                  ? AppColors.highlight
                                                  : AppColors.bg),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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

  String _bonusText(GameDef g, List<List<int?>> cells, int i) {
    final b = g.upperBonus!;
    var sum = 0;
    for (var r = 0; r < b.firstRows; r++) {
      sum += cells[r][i] ?? 0;
    }
    if (sum >= b.threshold) return '+${b.bonus}';
    return '$sum/${b.threshold}';
  }
}
