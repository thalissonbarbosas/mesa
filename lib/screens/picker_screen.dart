import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/game_icon.dart';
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
      sections.add(Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
        child: Text(c.toUpperCase(), style: labelStyle),
      ));
      for (final g in items) {
        sections.add(_GameTile(g));
      }
    }
    if (q.isEmpty && cat == null) {
      sections.add(const Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 6),
        child: Text('OUTRO JOGO', style: labelStyle),
      ));
      for (final g in freeGames) {
        sections.add(_GameTile(g));
      }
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
        selectedColor: AppColors.ink,
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.bg : AppColors.ink,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupScreen(game: g))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                GameIcon(g.id),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(g.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.3)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(8)),
                  child: Text(g.mode, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
