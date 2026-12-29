import 'package:flutter/material.dart';

import '../theme.dart';

class NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const NavItem(this.label, this.icon, this.activeIcon);
}

class MesaNavBar extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onNewGame;
  const MesaNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    required this.onNewGame,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _tab(0)),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.fromLTRB(10, 0, 14, 0)),
                  onPressed: onNewGame,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Novo jogo', textScaler: TextScaler.noScaling),
                ),
                const SizedBox(width: 8),
                Expanded(child: _tab(1)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int i) {
    final item = items[i];
    final active = i == index;
    final color = active ? AppColors.accent : AppColors.muted;
    void select() => onSelect(i);
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      onTap: select,
      excludeSemantics: true,
      child: Material(
        color: active ? AppColors.soft : Colors.transparent,
        borderRadius: BorderRadius.circular(radiusControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(radiusControl),
          onTap: select,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(active ? item.activeIcon : item.icon, size: 22, color: color),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
