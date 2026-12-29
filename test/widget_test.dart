import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesa/games.dart';
import 'package:mesa/main.dart';
import 'package:mesa/models.dart';
import 'package:mesa/store.dart';
import 'package:mesa/theme.dart';
import 'package:mesa/widgets/brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Store> openApp(WidgetTester tester, {void Function(Store)? seed}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 830);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final store = Store();
  await store.load();
  seed?.call(store);
  await tester.pumpWidget(PlacarApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

void seedTruco(Store store) {
  final truco = gameById('truco_paulista');
  final finished = store.create(truco, ['Lia', 'Caio'], 12, 0);
  store.finish(finished, 'Lia venceu');
  final active = store.create(truco, ['Nós', 'Eles'], 12, 0);
  store.update(active, {
    'scores': [9, 7],
    'wins': [0, 0],
  });
}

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
    await openApp(tester);
    expect(find.text('Mesa'), findsOneWidget);
    expect(find.text('Nenhuma partida em andamento'), findsOneWidget);
    await tester.tap(find.text('Novo jogo'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o jogo'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a partida mais recente aparece com o placar em placas', (tester) async {
    await openApp(tester, seed: seedTruco);
    final plates = find.byType(ScorePlates);
    expect(plates, findsOneWidget);
    for (final text in ['9', '7', 'Nós', 'Eles']) {
      expect(find.descendant(of: plates, matching: find.text(text)), findsOneWidget);
    }
    expect(find.text('Lia venceu'), findsNothing);
  });

  testWidgets('partidas separa terminadas, e ajustes fica no menu', (tester) async {
    final store = await openApp(tester, seed: seedTruco);
    await tester.tap(find.text('Terminadas'));
    await tester.pumpAndSettle();
    expect(find.text('Lia venceu'), findsOneWidget);
    expect(find.byType(ScorePlates), findsNothing);

    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma partida terminada'), findsOneWidget);
    expect(store.sessions.length, 1);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vibrar ao tocar'));
    await tester.pumpAndSettle();
    expect(store.haptics, isFalse);
  });

  testWidgets('voltar leva para as partidas em andamento', (tester) async {
    await openApp(tester, seed: seedTruco);
    for (final place in ['Ajustes', 'Terminadas']) {
      await tester.tap(find.text(place));
      await tester.pumpAndSettle();
      expect(find.byType(ScorePlates), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ScorePlates), findsOneWidget);
    }
  });

  testWidgets('novo jogo fica no meio do menu', (tester) async {
    await openApp(tester);
    expect(tester.getCenter(find.byType(FilledButton)).dx, closeTo(393 / 2, 1));
  });

  testWidgets('a marca do topo usa as cores do ícone sobre o fundo claro', (tester) async {
    await openApp(tester, seed: seedTruco);
    final colors = tester
        .widgetList<Container>(find.descendant(of: find.byType(MesaMark), matching: find.byType(Container)))
        .map((c) => (c.decoration! as BoxDecoration).color);
    expect(colors, [AppColors.accent, AppColors.highlight, AppColors.accent]);
  });
}
