import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

class MesaMark extends StatelessWidget {
  final double width;
  const MesaMark({super.key, required this.width});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: width * 0.8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [_plate(), _dot(width * 0.157), _plate()],
        ),
      ),
    );
  }

  Widget _plate() => Container(
        width: width * 0.372,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(width * 0.09),
        ),
      );
}

Widget _dot(double size) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.highlight, shape: BoxShape.circle),
    );

class ScorePlates extends StatelessWidget {
  static const maxPlayers = 4;

  final List<String> players;
  final List<int> totals;
  const ScorePlates({super.key, required this.players, required this.totals});

  @override
  Widget build(BuildContext context) {
    final duo = players.length == 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < players.length; i++) ...[
          if (i > 0)
            duo
                ? SizedBox(width: 32, height: _plateHeight, child: Center(child: _dot(12)))
                : const SizedBox(width: 8),
          Expanded(child: _plate(i)),
        ],
      ],
    );
  }

  static const _plateHeight = 88.0;

  Widget _plate(int i) => Column(
        children: [
          Container(
            height: _plateHeight,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(radiusControl),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatInt(totals[i]),
                style: numStyle(players.length == 2 ? 48 : 32, color: AppColors.onAccent),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            players[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      );
}
