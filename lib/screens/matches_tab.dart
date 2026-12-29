import 'package:flutter/material.dart';

import '../games.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/session_tile.dart';
import '../widgets/tab_page.dart';

class MatchesTab extends StatelessWidget {
  final bool finished;
  final ValueChanged<bool> onFinishedChanged;
  const MatchesTab({super.key, required this.finished, required this.onFinishedChanged});

  Future<void> _clear(BuildContext context) async {
    final store = StoreScope.read(context);
    final ok = await confirm(
      context,
      'Apagar terminadas?',
      'As partidas terminadas serão apagadas do aparelho.',
      ok: 'Apagar',
    );
    if (ok) store.deleteFinished();
  }

  @override
  Widget build(BuildContext context) {
    final sessions = StoreScope.of(context).sessions.where((s) => s.finished == finished).toList();
    return TabPage(
      title: 'Mesa',
      leading: const MesaMark(width: 40),
      action: finished && sessions.isNotEmpty
          ? TextButton(onPressed: () => _clear(context), child: const Text('Limpar'))
          : null,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SegmentedButton<bool>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Em andamento')),
              ButtonSegment(value: true, label: Text('Terminadas')),
            ],
            selected: {finished},
            onSelectionChanged: (s) => onFinishedChanged(s.first),
          ),
        ),
        if (sessions.isEmpty)
          finished ? _noFinished : _noActive
        else
          for (final s in sessions)
            SessionTile(s, key: ValueKey(s.id), featured: !finished && s == sessions.first),
      ],
    );
  }

  static const _noFinished = EmptyMessage(
    visual: Icon(Icons.emoji_events_outlined, size: 64, color: AppColors.accent),
    title: 'Nenhuma partida terminada',
    message: 'O resultado aparece aqui quando a partida acaba.',
  );

  static final _noActive = EmptyMessage(
    visual: const MesaMark(width: 120),
    title: 'Nenhuma partida em andamento',
    message: 'São ${allGames.length} jogos para marcar. '
        'Tudo fica salvo no aparelho, sem anúncios e sem conta.',
  );
}
