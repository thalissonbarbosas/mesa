import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesa/games.dart';
import 'package:mesa/main.dart';
import 'package:mesa/models.dart';
import 'package:mesa/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('lista de jogos', () {
    test('tem 50 jogos com ids únicos', () {
      expect(allGames.length, 50);
      final ids = allGames.map((g) => g.id).toSet();
      expect(ids.length, allGames.length);
    });

    test('configurações coerentes', () {
      for (final g in [...allGames, ...freeGames]) {
        expect(g.minPlayers <= g.defaultPlayers || g.teams, isTrue, reason: g.id);
        expect(g.minPlayers <= g.maxPlayers, isTrue, reason: g.id);
        if (g.usesTarget) expect(g.target, isNotNull, reason: g.id);
        if (g.engine == Engine.categories) expect(g.categories, isNotEmpty, reason: g.id);
        if (g.engine == Engine.duel) expect(g.maxPlayers, 2, reason: g.id);
        expect(g.steps, isNotEmpty, reason: g.id);
      }
    });
  });

  group('regras de vitória', () {
    test('meta: ganha quem chega primeiro', () {
      final g = gameById('uno');
      expect(evaluate(g, [300, 499], 500).over, isFalse);
      final o = evaluate(g, [520, 499], 500);
      expect(o.over, isTrue);
      expect(o.winners, [0]);
    });

    test('copas: alguém chega a 100, ganha quem tem menos', () {
      final g = gameById('copas');
      final o = evaluate(g, [101, 40, 60, 75], 100);
      expect(o.over, isTrue);
      expect(o.winners, [1]);
    });

    test('chinchón: passou do limite sai; último ganha', () {
      final g = gameById('chinchon');
      final mid = evaluate(g, [101, 40, 60], 100);
      expect(mid.over, isFalse);
      expect(mid.eliminated, {0});
      expect(evaluate(g, [100, 40, 60], 100).eliminated, isEmpty);
      final end = evaluate(g, [101, 120, 60], 100);
      expect(end.over, isTrue);
      expect(end.winners, [2]);
    });

    test('magic: quem zera sai; último em pé ganha', () {
      final g = gameById('magic');
      expect(evaluate(g, [0, 5, 3], null).eliminated, {0});
      final o = evaluate(g, [0, 5, 0], null);
      expect(o.over, isTrue);
      expect(o.winners, [1]);
    });

    test('pokémon: ganha quem zera os prêmios', () {
      final g = gameById('pokemon');
      final o = evaluate(g, [2, 0], null);
      expect(o.winners, [1]);
    });

    test('sushi go: termina após 3 rodadas', () {
      final g = gameById('sushi_go');
      expect(evaluate(g, [10, 20], null, roundsPlayed: 2).over, isFalse);
      expect(evaluate(g, [10, 20], null, roundsPlayed: 3).winners, [1]);
    });

    test('phase 10: encerrar escolhe o menor', () {
      final g = gameById('phase10');
      expect(evaluate(g, [50, 20, 80], null, forceEnd: true).winners, [1]);
    });

    test('empate devolve os dois', () {
      final g = gameById('rouba_monte');
      expect(evaluate(g, [20, 20, 5], null, forceEnd: true).winners, [0, 1]);
    });
  });

  group('cálculos', () {
    test('malas e buenas', () {
      expect(malasBuenas(8, 30), '8 malas');
      expect(malasBuenas(21, 30), '6 buenas');
      expect(malasBuenas(15, 30), '15 malas');
    });

    test('formatação de números', () {
      expect(formatInt(3000), '3.000');
      expect(formatInt(-150), '−150');
      expect(formatInt(10000), '10.000');
      expect(formatInt(7), '7');
    });

    test('bônus do yahtzee', () {
      final g = gameById('yahtzee');
      final cells = List.generate(g.categories.length, (_) => List<int?>.filled(1, null));
      for (var r = 0; r < 6; r++) {
        cells[r][0] = (r + 1) * 3; // 3,6,9,12,15,18 = 63
      }
      expect(categoryTotals(g, cells, 1), [63 + 35]);
    });

    test('totais da planilha', () {
      expect(sheetTotals([
        [450, 320],
        [610, -150],
      ], 2), [1060, 170]);
    });
  });

  testWidgets('app abre na tela inicial', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await tester.pumpWidget(PlacarApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Mesa'), findsOneWidget);
    expect(find.text('Novo jogo'), findsOneWidget);
    await tester.tap(find.text('Novo jogo'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o jogo'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
