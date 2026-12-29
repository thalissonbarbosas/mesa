import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/game_icon.dart';
import 'game_router.dart';
import 'picker_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final active = store.sessions.where((s) => !s.finished).toList();
    final done = store.sessions.where((s) => s.finished).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(12)),
                      child: const _Logo(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Mesa',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
                    ),
                    IconButton(
                      tooltip: 'Ajustes',
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => _settings(context),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              sliver: SliverToBoxAdapter(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PickerScreen())),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Novo jogo'),
                ),
              ),
            ),
            if (store.sessions.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Escolha um jogo para começar.\nTudo fica salvo no aparelho, sem anúncios e sem conta.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 16, height: 1.5),
                    ),
                  ),
                ),
              ),
            if (active.isNotEmpty) ...[
              const _Header('EM ANDAMENTO'),
              SliverList.list(children: [for (final s in active) _SessionTile(s)]),
            ],
            if (done.isNotEmpty) ...[
              _Header('TERMINADAS',
                  action: TextButton(
                    onPressed: () async {
                      final ok = await confirm(context, 'Apagar terminadas?',
                          'As partidas terminadas serão apagadas do aparelho.', ok: 'Apagar');
                      if (ok) store.deleteFinished();
                    },
                    child: const Text('Limpar'),
                  )),
              SliverList.list(children: [for (final s in done) _SessionTile(s)]),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (c) {
        final store = StoreScope.of(c);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('Tela sempre acesa', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Durante a partida a tela não apaga'),
                  value: store.keepAwake,
                  onChanged: store.setKeepAwake,
                ),
                SwitchListTile(
                  title: const Text('Vibrar ao tocar', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: store.haptics,
                  onChanged: store.setHaptics,
                ),
                SwitchListTile(
                  title: const Text('Placar face a face', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Vira o lado de cima para quem está do outro lado da mesa'),
                  value: store.faceToFace,
                  onChanged: store.setFaceToFace,
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    'O Mesa não tem anúncios, não pede conta e não envia seus dados. Tudo fica neste aparelho.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _bar(),
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
          ),
          _bar(),
        ],
      ),
    );
  }

  Widget _bar() => Container(
        width: 10,
        height: 22,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.bg, width: 2),
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class _Header extends StatelessWidget {
  final String text;
  final Widget? action;
  const _Header(this.text, {this.action});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 6),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            Expanded(child: Text(text, style: labelStyle)),
            if (action != null) action!,
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final Session s;
  const _SessionTile(this.s);

  String _scoreLine(GameDef g) {
    final st = s.state;
    List<int> totals;
    switch (g.engine) {
      case Engine.duel:
        totals = intList(st['scores']);
        break;
      case Engine.counter:
        totals = intList(st['values']);
        break;
      case Engine.sheet:
        totals = sheetTotals(intMatrix(st['rounds']), s.players.length);
        break;
      case Engine.categories:
        totals = categoryTotals(g, nullableMatrix(st['cells']), s.players.length);
        break;
    }
    final parts = <String>[];
    for (var i = 0; i < s.players.length && i < totals.length; i++) {
      parts.add('${s.players[i]} ${formatInt(totals[i])}');
    }
    return parts.join(' · ');
  }

  String _when() {
    final d = DateTime.now().difference(s.updatedAt);
    if (d.inMinutes < 1) return 'agora';
    if (d.inMinutes < 60) return 'há ${d.inMinutes} min';
    if (d.inHours < 24) return 'há ${d.inHours} h';
    if (d.inDays == 1) return 'ontem';
    return 'há ${d.inDays} dias';
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final g = gameById(s.gameId);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openSession(context, s),
          onLongPress: () async {
            final ok = await confirm(context, 'Apagar partida?', '${g.name} será apagada do aparelho.', ok: 'Apagar');
            if (ok) store.delete(s);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Row(
              children: [
                GameIcon(
                  s.gameId,
                  color: s.finished ? AppColors.muted : AppColors.ink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(g.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 8),
                          Text(_when(), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.finished ? (s.result ?? 'Terminada') : _scoreLine(g),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: s.finished ? AppColors.accent : AppColors.muted,
                          fontWeight: s.finished ? FontWeight.w600 : FontWeight.w400,
                          fontFeatures: tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
