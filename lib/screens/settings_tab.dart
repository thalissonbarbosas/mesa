import 'package:flutter/material.dart';

import '../scope.dart';
import '../theme.dart';
import '../widgets/tab_page.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return TabPage(
      title: 'Ajustes',
      children: [
        const SectionLabel('Durante a partida'),
        _group([
          _switch(
            Icons.light_mode_outlined,
            'Tela sempre acesa',
            'Durante a partida a tela não apaga',
            store.keepAwake,
            store.setKeepAwake,
          ),
          _switch(
            Icons.vibration_rounded,
            'Vibrar ao tocar',
            null,
            store.haptics,
            store.setHaptics,
          ),
          _switch(
            Icons.swap_vert_rounded,
            'Placar face a face',
            'Vira o lado de cima para quem está do outro lado da mesa',
            store.faceToFace,
            store.setFaceToFace,
          ),
        ]),
        const SectionLabel('Seus dados'),
        _group([
          const ListTile(
            contentPadding: _tilePadding,
            leading: _TileIcon(Icons.phone_android_rounded),
            title: Text('Tudo fica neste aparelho', style: _titleStyle),
            subtitle: Text('O Mesa não tem anúncios, não pede conta e não envia seus dados', style: _subtitleStyle),
          ),
        ]),
      ],
    );
  }

  static const _tilePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
  static const _titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const _subtitleStyle = TextStyle(fontSize: 14, color: AppColors.muted, height: 1.35, letterSpacing: 0);

  Widget _group(List<Widget> tiles) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radiusCard),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, tile) in tiles.indexed) ...[
              if (i > 0) const Divider(indent: 68),
              tile,
            ],
          ],
        ),
      ),
    );
  }

  Widget _switch(IconData icon, String title, String? subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: _tilePadding,
      secondary: _TileIcon(icon),
      title: Text(title, style: _titleStyle),
      subtitle: subtitle == null ? null : Text(subtitle, style: _subtitleStyle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _TileIcon extends StatelessWidget {
  final IconData icon;
  const _TileIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 22, color: AppColors.accent),
    );
  }
}
