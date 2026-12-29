import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/game_icon.dart';
import '../widgets/tab_page.dart';
import 'setup_screen.dart';

class PickerScreen extends StatefulWidget {
  const PickerScreen({super.key});

  @override
  State<PickerScreen> createState() => _PickerScreenState();
}

class _PickerScreenState extends State<PickerScreen> {
  String query = '';
  String? cat;

  String _norm(String s) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final low = s.toLowerCase();
    final b = StringBuffer();
    for (final ch in low.split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final q = _norm(query.trim());
    final list = allGames.where((g) {
      if (cat != null && g.category != cat) return false;
      if (q.isEmpty) return true;
      return _norm(g.name).contains(q) || _norm(g.mode).contains(q);
    }).toList();

    final sections = <Widget>[];
    for (final c in categoriesOrder) {
      final items = list.where((g) => g.category == c).toList();
      if (items.isEmpty) continue;
      sections.addAll([SectionLabel(c), _GameGroup(items)]);
    }
    if (q.isEmpty && cat == null) {
      sections.addAll(const [SectionLabel('Outro jogo'), _GameGroup(freeGames)]);
    }
    if (sections.isEmpty) {
      sections.add(const Padding(
        padding: EdgeInsets.all(32),
        child: Text('Nenhum jogo encontrado. Use um modo livre em "Outro jogo".',
            textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Escolha o jogo')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: const InputDecoration(
                hintText: 'Buscar jogo',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('Todos', cat == null, () => setState(() => cat = null)),
                for (final c in categoriesOrder) _chip(c, cat == c, () => setState(() => cat = c)),
              ],
            ),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 32), children: sections),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.accent,
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.onAccent : AppColors.ink,
        ),
      ),
    );
  }
}

class _GameGroup extends StatelessWidget {
  final List<GameDef> games;
  const _GameGroup(this.games);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radiusCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, g) in games.indexed) ...[
              if (i > 0) const Divider(indent: 68),
              _GameTile(g),
            ],
          ],
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  final GameDef g;
  const _GameTile(this.g);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupScreen(game: g))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            GameIcon(g.id),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text(g.mode, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    g.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
