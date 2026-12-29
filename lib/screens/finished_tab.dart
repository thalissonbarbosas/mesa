import 'package:flutter/material.dart';

import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/session_tile.dart';
import '../widgets/tab_page.dart';

class FinishedTab extends StatelessWidget {
  const FinishedTab({super.key});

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
    final done = StoreScope.of(context).sessions.where((s) => s.finished).toList();
    return TabPage(
      title: 'Terminadas',
      action: done.isEmpty ? null : TextButton(onPressed: () => _clear(context), child: const Text('Limpar')),
      children: [
        if (done.isEmpty)
          const EmptyMessage(
            visual: Icon(Icons.emoji_events_outlined, size: 64, color: AppColors.accent),
            title: 'Nenhuma partida terminada',
            message: 'O resultado aparece aqui quando a partida acaba.',
          )
        else
          for (final s in done) SessionTile(s, key: ValueKey(s.id)),
      ],
    );
  }
}
