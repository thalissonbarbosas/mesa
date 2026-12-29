import 'package:flutter/material.dart';

import '../theme.dart';

class TabPage extends StatelessWidget {
  final String title;
  final Widget? leading;
  final Widget? action;
  final List<Widget> children;
  const TabPage({super.key, required this.title, this.leading, this.action, required this.children});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
                ),
                if (action != null) action!,
              ],
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(text, style: labelStyle),
    );
  }
}

class EmptyMessage extends StatelessWidget {
  final Widget visual;
  final String title;
  final String message;
  const EmptyMessage({super.key, required this.visual, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 120, 32, 32),
      child: Column(
        children: [
          visual,
          const SizedBox(height: 32),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }
}
