import 'games.dart';
import 'models.dart';

/// Totais atuais de cada jogador/equipe, qualquer que seja o tipo de tela.
List<int> totalsFor(Session s) {
  final g = gameById(s.gameId);
  final n = s.players.length;
  switch (g.engine) {
    case Engine.duel:
      return intList(s.state['scores']);
    case Engine.counter:
      final values = intList(s.state['values']);
      final sec = intList(s.state['secondary']);
      final loseAt = g.secondary?.loseAt;
      if (loseAt != null) {
        for (var i = 0; i < values.length && i < sec.length; i++) {
          if (sec[i] >= loseAt) values[i] = 0;
        }
      }
      return values;
    case Engine.sheet:
      return sheetTotals(intMatrix(s.state['rounds']), n);
    case Engine.categories:
      return categoryTotals(g, nullableMatrix(s.state['cells']), n);
  }
}

/// Situação da partida (null no duelo, que só termina quando a mesa decide).
Outcome? outcomeFor(Session s) {
  final g = gameById(s.gameId);
  switch (g.engine) {
    case Engine.duel:
      return null;
    case Engine.counter:
      return evaluate(g, totalsFor(s), s.target);
    case Engine.sheet:
      return evaluate(g, totalsFor(s), s.target, roundsPlayed: intMatrix(s.state['rounds']).length);
    case Engine.categories:
      final cells = nullableMatrix(s.state['cells']);
      final filled = cells.isNotEmpty && cells.every((r) => r.every((c) => c != null));
      return filled ? evaluate(g, totalsFor(s), null, forceEnd: true) : const Outcome();
  }
}

String winnersText(Session s, List<int> winners) {
  if (winners.isEmpty) return 'Partida encerrada';
  final names = winners.map((i) => s.players[i]).toList();
  if (names.length == 1) {
    final g = gameById(s.gameId);
    final n = names.first;
    if (g.teams && n == 'Nós') return 'Nós vencemos';
    if (g.teams && n == 'Eles') return 'Eles venceram';
    return '$n venceu';
  }
  return 'Empate: ${names.join(' e ')}';
}
