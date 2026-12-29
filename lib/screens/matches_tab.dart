import 'package:flutter/material.dart';

import '../games.dart';
import '../scope.dart';
import '../widgets/brand.dart';
import '../widgets/session_tile.dart';
import '../widgets/tab_page.dart';

class MatchesTab extends StatelessWidget {
  const MatchesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final active = StoreScope.of(context).sessions.where((s) => !s.finished).toList();
    return TabPage(
      title: 'Mesa',
      leading: const MesaMark(width: 40),
      children: [
        if (active.isEmpty)
          EmptyMessage(
            visual: const MesaMark(width: 120),
            title: 'Nenhuma partida em andamento',
            message: 'São ${allGames.length} jogos para marcar. '
                'Tudo fica salvo no aparelho, sem anúncios e sem conta.',
          )
        else ...[
          const SectionLabel('Em andamento'),
          for (final s in active) SessionTile(s, key: ValueKey(s.id), featured: s == active.first),
        ],
      ],
    );
  }
}
