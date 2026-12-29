import 'package:flutter/material.dart';

import '../games.dart';
import '../logic.dart';
import '../models.dart';
import '../scope.dart';
import '../screens/game_router.dart';
import '../theme.dart';
import 'brand.dart';
import 'common.dart';
import 'game_icon.dart';

class SessionTile extends StatelessWidget {
  final Session session;
  final bool featured;
  const SessionTile(this.session, {super.key, this.featured = false});

  String _scoreLine() {
    final totals = totalsFor(session);
    return [
      for (var i = 0; i < session.players.length && i < totals.length; i++)
        '${session.players[i]} ${formatInt(totals[i])}',
    ].join(' · ');
  }

  String _when() {
    final d = DateTime.now().difference(session.updatedAt);
    if (d.inMinutes < 1) return 'agora';
    if (d.inMinutes < 60) return 'há ${d.inMinutes} min';
    if (d.inHours < 24) return 'há ${d.inHours} h';
    if (d.inDays == 1) return 'ontem';
    return 'há ${d.inDays} dias';
  }

  Future<void> _delete(BuildContext context, String game) async {
    final store = StoreScope.read(context);
    final ok = await confirm(context, 'Apagar partida?', '$game será apagada do aparelho.', ok: 'Apagar');
    if (ok) store.delete(session);
  }

  @override
  Widget build(BuildContext context) {
    final g = gameById(session.gameId);
    final plates = featured && session.players.length <= ScorePlates.maxPlayers;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(radiusCard),
          onTap: () => openSession(context, session),
          onLongPress: () => _delete(context, g.name),
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, plates ? 16 : 12),
            child: Column(
              children: [
                _heading(g, showScore: !plates),
                if (plates) ...[
                  const SizedBox(height: 16),
                  ScorePlates(players: session.players, totals: totalsFor(session)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(GameDef g, {required bool showScore}) {
    final done = session.finished;
    return Row(
      children: [
        GameIcon(session.gameId, color: done ? AppColors.muted : AppColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      g.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_when(), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
              if (showScore) ...[
                const SizedBox(height: 4),
                Text(
                  done ? (session.result ?? 'Terminada') : _scoreLine(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: done ? AppColors.accent : AppColors.muted,
                    fontWeight: done ? FontWeight.w600 : FontWeight.w400,
                    fontFeatures: tabular,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ],
    );
  }
}
