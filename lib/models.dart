import 'dart:convert';

/// Os 4 motores de tela do app. Cada jogo é só uma configuração de um deles.
enum Engine { duel, counter, sheet, categories }

/// Como se decide o vencedor.
enum WinRule {
  /// Ganha quem chegar primeiro na meta (ou passar dela).
  reachTarget,

  /// Quando alguém chega na meta, o jogo acaba e ganha quem tem MENOS pontos.
  lowestWhenTargetReached,

  /// Quem passa do limite é eliminado. O último que sobrar ganha.
  eliminatedOverLimit,

  /// O contador desce. Quem chega a 0 está fora. O último que sobrar ganha.
  lastStanding,

  /// O contador desce. Ganha quem chegar a 0 primeiro (ex.: cartas de prêmio).
  firstToZero,

  /// Sem meta: a partida termina quando vocês decidirem. Ganha quem tem mais.
  highestAtEnd,

  /// Sem meta: a partida termina quando vocês decidirem. Ganha quem tem menos.
  lowestAtEnd,
}

class QuickButton {
  final String label;
  final int value;
  const QuickButton(this.label, this.value);
}

class Secondary {
  final String label;
  final int start;
  final int? loseAt;

  /// Se true, mostra "força = principal + secundário" (Munchkin).
  final bool sumWithPrimary;
  final String? sumLabel;
  const Secondary(this.label,
      {this.start = 0, this.loseAt, this.sumWithPrimary = false, this.sumLabel});
}

class CategoryDef {
  final String name;
  final List<int> chips;
  final bool allowNegative;

  /// A casa sempre desconta pontos (ex.: bilhetes não cumpridos): o valor digitado vira negativo.
  final bool subtracts;
  const CategoryDef(this.name, {this.chips = const [], this.allowNegative = false, this.subtracts = false});
}

class UpperBonus {
  final int firstRows;
  final int threshold;
  final int bonus;
  const UpperBonus(this.firstRows, this.threshold, this.bonus);
}

class HelperItem {
  final String label;

  /// Pontos por unidade. Se null, o usuário digita o valor direto.
  final int? perUnit;
  final bool negative;
  final bool toggle;
  const HelperItem(this.label, {this.perUnit, this.negative = false, this.toggle = false});
}

class GameDef {
  final String id;
  final String name;
  final String category;
  final Engine engine;
  final String mode;
  final String summary;
  final String? note;
  final bool houseRule;

  final int minPlayers;
  final int maxPlayers;
  final int defaultPlayers;
  final bool teams;

  final WinRule winRule;
  final int? target;
  final List<int> targetOptions;
  final Map<int, int>? targetByPlayers;

  // duelo
  final List<QuickButton> quickButtons;
  final bool malasBuenas;
  final int? specialHandAt;
  final String? specialHandLabel;

  // contador
  final int start;
  final List<int> startOptions;
  final List<int> steps;
  final String counterLabel;
  final Secondary? secondary;

  // planilha de rodadas
  final int? fixedRounds;
  final bool allowNegative;
  final List<HelperItem>? helper;
  final String roundLabel;

  // planilha de categorias
  final List<CategoryDef> categories;
  final UpperBonus? upperBonus;

  const GameDef({
    required this.id,
    required this.name,
    required this.category,
    required this.engine,
    required this.mode,
    required this.summary,
    this.note,
    this.houseRule = false,
    this.minPlayers = 2,
    this.maxPlayers = 8,
    this.defaultPlayers = 2,
    this.teams = false,
    this.winRule = WinRule.highestAtEnd,
    this.target,
    this.targetOptions = const [],
    this.targetByPlayers,
    this.quickButtons = const [],
    this.malasBuenas = false,
    this.specialHandAt,
    this.specialHandLabel,
    this.start = 0,
    this.startOptions = const [],
    this.steps = const [1],
    this.counterLabel = 'pontos',
    this.secondary,
    this.fixedRounds,
    this.allowNegative = true,
    this.helper,
    this.roundLabel = 'Rodada',
    this.categories = const [],
    this.upperBonus,
  });

  bool get usesTarget =>
      winRule == WinRule.reachTarget ||
      winRule == WinRule.lowestWhenTargetReached ||
      winRule == WinRule.eliminatedOverLimit;

  bool get lowerIsBetter =>
      winRule == WinRule.lowestWhenTargetReached ||
      winRule == WinRule.lowestAtEnd ||
      winRule == WinRule.eliminatedOverLimit ||
      winRule == WinRule.firstToZero;
}

/// Uma partida salva. Todo o estado mutável fica em [state] (JSON simples),
/// assim o "desfazer" é só guardar cópias anteriores.
class Session {
  final String id;
  final String gameId;
  final DateTime createdAt;
  DateTime updatedAt;
  List<String> players;
  int? target;
  int start;
  Map<String, dynamic> state;
  List<String> undo;
  List<String> log;
  bool finished;
  String? result;

  Session({
    required this.id,
    required this.gameId,
    required this.createdAt,
    required this.updatedAt,
    required this.players,
    required this.target,
    required this.start,
    required this.state,
    List<String>? undo,
    List<String>? log,
    this.finished = false,
    this.result,
  })  : undo = undo ?? [],
        log = log ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'players': players,
        'target': target,
        'start': start,
        'state': state,
        'undo': undo,
        'log': log,
        'finished': finished,
        'result': result,
      };

  static Session fromJson(Map<String, dynamic> j) => Session(
        id: j['id'] as String,
        gameId: j['gameId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        players: (j['players'] as List).map((e) => e.toString()).toList(),
        target: j['target'] as int?,
        start: (j['start'] as int?) ?? 0,
        state: Map<String, dynamic>.from(j['state'] as Map),
        undo: ((j['undo'] as List?) ?? []).map((e) => e.toString()).toList(),
        log: ((j['log'] as List?) ?? []).map((e) => e.toString()).toList(),
        finished: (j['finished'] as bool?) ?? false,
        result: j['result'] as String?,
      );
}

Map<String, dynamic> cloneState(Map<String, dynamic> s) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(s)) as Map);

List<int> intList(dynamic v) => ((v as List?) ?? []).map((e) => (e as num).toInt()).toList();

List<List<int>> intMatrix(dynamic v) =>
    ((v as List?) ?? []).map((row) => intList(row)).toList();

List<List<int?>> nullableMatrix(dynamic v) => ((v as List?) ?? [])
    .map((row) => ((row as List).map((e) => e == null ? null : (e as num).toInt()).toList()))
    .toList();

/// Estado inicial de uma partida nova.
Map<String, dynamic> initialState(GameDef g, int players, int start) {
  switch (g.engine) {
    case Engine.duel:
      return {
        'scores': List<int>.filled(players, 0),
        'wins': List<int>.filled(players, 0),
      };
    case Engine.counter:
      return {
        'values': List<int>.filled(players, start),
        'secondary': List<int>.filled(players, g.secondary?.start ?? 0),
      };
    case Engine.sheet:
      return {'rounds': <List<int>>[]};
    case Engine.categories:
      return {
        'cells': List.generate(g.categories.length, (_) => List<int?>.filled(players, null)),
      };
  }
}

/// Total por jogador para planilhas.
List<int> sheetTotals(List<List<int>> rounds, int players) {
  final t = List<int>.filled(players, 0);
  for (final r in rounds) {
    for (var i = 0; i < players && i < r.length; i++) {
      t[i] += r[i];
    }
  }
  return t;
}

int categoryBonus(GameDef g, List<List<int?>> cells, int player) {
  final b = g.upperBonus;
  if (b == null) return 0;
  var sum = 0;
  for (var r = 0; r < b.firstRows && r < cells.length; r++) {
    sum += cells[r][player] ?? 0;
  }
  return sum >= b.threshold ? b.bonus : 0;
}

List<int> categoryTotals(GameDef g, List<List<int?>> cells, int players) {
  final t = List<int>.filled(players, 0);
  for (final row in cells) {
    for (var i = 0; i < players; i++) {
      t[i] += row[i] ?? 0;
    }
  }
  for (var i = 0; i < players; i++) {
    t[i] += categoryBonus(g, cells, i);
  }
  return t;
}

/// Resultado de uma verificação de vencedor.
class Outcome {
  final List<int> winners;
  final Set<int> eliminated;
  final bool over;
  const Outcome({this.winners = const [], this.eliminated = const {}, this.over = false});
}

List<int> _bestIndexes(List<int> totals, bool lower, Set<int> skip) {
  int? best;
  for (var i = 0; i < totals.length; i++) {
    if (skip.contains(i)) continue;
    final v = totals[i];
    if (best == null || (lower ? v < best : v > best)) best = v;
  }
  if (best == null) return [];
  return [
    for (var i = 0; i < totals.length; i++)
      if (!skip.contains(i) && totals[i] == best) i
  ];
}

/// Decide se a partida acabou, a partir dos totais atuais.
/// [forceEnd] = os jogadores tocaram em "Encerrar".
Outcome evaluate(GameDef g, List<int> totals, int? target,
    {int roundsPlayed = 0, bool forceEnd = false}) {
  switch (g.winRule) {
    case WinRule.reachTarget:
      if (target != null && totals.any((v) => v >= target)) {
        return Outcome(winners: _bestIndexes(totals, false, {}), over: true);
      }
      break;
    case WinRule.lowestWhenTargetReached:
      if (target != null && totals.any((v) => v >= target)) {
        return Outcome(winners: _bestIndexes(totals, true, {}), over: true);
      }
      break;
    case WinRule.eliminatedOverLimit:
      if (target != null) {
        final out = <int>{
          for (var i = 0; i < totals.length; i++)
            if (totals[i] > target) i
        };
        if (out.length >= totals.length - 1 && out.isNotEmpty) {
          final alive = [
            for (var i = 0; i < totals.length; i++)
              if (!out.contains(i)) i
          ];
          final winners = alive.isNotEmpty ? alive : _bestIndexes(totals, true, {});
          return Outcome(winners: winners, eliminated: out, over: true);
        }
        if (out.isNotEmpty) return Outcome(eliminated: out);
      }
      break;
    case WinRule.lastStanding:
      final out = <int>{
        for (var i = 0; i < totals.length; i++)
          if (totals[i] <= 0) i
      };
      if (totals.length > 1 && out.length >= totals.length - 1) {
        final alive = [
          for (var i = 0; i < totals.length; i++)
            if (!out.contains(i)) i
        ];
        return Outcome(winners: alive, eliminated: out, over: true);
      }
      if (out.isNotEmpty) return Outcome(eliminated: out);
      break;
    case WinRule.firstToZero:
      final zero = [
        for (var i = 0; i < totals.length; i++)
          if (totals[i] <= 0) i
      ];
      if (zero.isNotEmpty) return Outcome(winners: zero, over: true);
      break;
    case WinRule.highestAtEnd:
    case WinRule.lowestAtEnd:
      // modo livre com meta opcional
      if (target != null && totals.any((v) => v >= target)) {
        return Outcome(winners: _bestIndexes(totals, g.lowerIsBetter, {}), over: true);
      }
      break;
  }
  if (g.fixedRounds != null && roundsPlayed >= g.fixedRounds!) {
    return Outcome(winners: _bestIndexes(totals, g.lowerIsBetter, {}), over: true);
  }
  if (forceEnd) {
    final lower = g.winRule == WinRule.firstToZero ? true : g.lowerIsBetter;
    final skip = g.winRule == WinRule.lastStanding
        ? {for (var i = 0; i < totals.length; i++) if (totals[i] <= 0) i}
        : <int>{};
    return Outcome(winners: _bestIndexes(totals, lower, skip), over: true);
  }
  return const Outcome();
}

/// Texto de "malas e buenas" do truco argentino/uruguaio.
String malasBuenas(int score, int target) {
  final half = target ~/ 2;
  if (score <= half) return '$score malas';
  return '${score - half} buenas';
}

String formatInt(int v) {
  final neg = v < 0;
  var s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return (neg ? '−' : '') + buf.toString();
}
