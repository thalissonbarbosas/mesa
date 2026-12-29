import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

export '../logic.dart' show winnersText;

import '../games.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';

/// Teclado numérico próprio (mais rápido que o teclado do sistema na mesa).
/// Se [addSubtract] for true, mostra "Tirar" e "Somar" e devolve o valor com sinal.
Future<int?> showNumberPad(
  BuildContext context, {
  required String title,
  String? subtitle,
  int? initial,
  bool allowNegative = true,
  List<int> chips = const [],
  bool addSubtract = false,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _NumberPad(
      title: title,
      subtitle: subtitle,
      initial: initial,
      allowNegative: allowNegative,
      chips: chips,
      addSubtract: addSubtract,
    ),
  );
}

class _NumberPad extends StatefulWidget {
  final String title;
  final String? subtitle;
  final int? initial;
  final bool allowNegative;
  final List<int> chips;
  final bool addSubtract;
  const _NumberPad({
    required this.title,
    this.subtitle,
    this.initial,
    required this.allowNegative,
    required this.chips,
    required this.addSubtract,
  });

  @override
  State<_NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<_NumberPad> {
  String digits = '';
  bool negative = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null && i != 0) {
      negative = i < 0;
      digits = i.abs().toString();
    }
  }

  int get value {
    final v = int.tryParse(digits) ?? 0;
    return negative ? -v : v;
  }

  void _press(String d) {
    StoreScope.read(context).tap();
    setState(() {
      if (digits.length >= 7) return;
      if (digits == '0') digits = '';
      digits += d;
    });
  }

  void _back() {
    StoreScope.read(context).tap();
    setState(() {
      if (digits.isNotEmpty) digits = digits.substring(0, digits.length - 1);
    });
  }

  Widget _key(Widget child, VoidCallback? onTap, {Color? bg, String? semantics}) {
    return Semantics(
      button: true,
      label: semantics,
      child: Material(
        color: bg ?? AppColors.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(height: 58, child: Center(child: child)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = digits.isEmpty ? '0' : formatInt(int.parse(digits));
    final keyText = TextStyle(fontFamily: fontFamily, fontSize: 26, fontWeight: FontWeight.w600, color: AppColors.ink);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            if (widget.subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(widget.subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  if (!widget.addSubtract && negative)
                    Text('−', style: numStyle(44, color: AppColors.accent)),
                  Expanded(
                    child: Text(shown, textAlign: TextAlign.right, style: numStyle(44)),
                  ),
                ],
              ),
            ),
            if (widget.chips.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in widget.chips)
                    ActionChip(
                      label: Text(formatInt(c),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      backgroundColor: AppColors.card,
                      side: const BorderSide(color: AppColors.line),
                      onPressed: () {
                        if (widget.addSubtract) {
                          setState(() {
                            digits = c.abs().toString();
                          });
                        } else {
                          Navigator.pop(context, c);
                        }
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                  _key(Text(d, style: keyText), () => _press(d)),
                (!widget.addSubtract && widget.allowNegative)
                    ? _key(Text('±', style: keyText), () => setState(() => negative = !negative),
                        semantics: 'Trocar sinal')
                    : _key(Text('00', style: keyText), () {
                        _press('0');
                        _press('0');
                      }),
                _key(Text('0', style: keyText), () => _press('0')),
                _key(const Icon(Icons.backspace_outlined, color: AppColors.ink), _back, semantics: 'Apagar'),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.addSubtract)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
                      onPressed: () => Navigator.pop(context, -(int.tryParse(digits) ?? 0)),
                      child: const Text('− Tirar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, int.tryParse(digits) ?? 0),
                      child: const Text('+ Somar'),
                    ),
                  ),
                ],
              )
            else
              FilledButton(
                onPressed: () => Navigator.pop(context, value),
                child: const Text('Confirmar'),
              ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String message, {String ok = 'Confirmar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Mostra o vencedor. Devolve true se o usuário quiser jogar de novo.
Future<bool> showWinner(BuildContext context, String text, {String again = 'Jogar de novo'}) async {
  final store = StoreScope.read(context);
  store.bigTap();
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.emoji_events_outlined, size: 40, color: AppColors.accent),
      title: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 26)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ver placar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(again),
        ),
      ],
    ),
  );
  return r ?? false;
}

void showHistory(BuildContext context, Session s) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(c).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Histórico', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            Expanded(
              child: s.log.isEmpty
                  ? const Center(child: Text('Nada marcado ainda.', style: TextStyle(color: AppColors.muted)))
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: s.log.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(s.log[s.log.length - 1 - i], style: const TextStyle(fontSize: 15)),
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> renamePlayers(BuildContext context, Session s) async {
  final store = StoreScope.read(context);
  final ctrls = [for (final p in s.players) TextEditingController(text: p)];
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Nomes', style: TextStyle(fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < ctrls.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: ctrls[i],
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: 'Jogador ${i + 1}'),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  if (ok == true) {
    final names = <String>[];
    for (var i = 0; i < ctrls.length; i++) {
      final t = ctrls[i].text.trim();
      names.add(t.isEmpty ? s.players[i] : t);
    }
    store.rename(s, names);
  }
  for (final c in ctrls) {
    c.dispose();
  }
}

/// Barra de topo comum às telas de jogo.
class GameAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Session session;
  final String? subtitle;
  final VoidCallback? onEnd;
  const GameAppBar({super.key, required this.session, this.subtitle, this.onEnd});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final g = gameById(session.gameId);
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle != null)
            Text(subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w500)),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Desfazer',
          icon: const Icon(Icons.undo_rounded),
          onPressed: session.undo.isEmpty
              ? null
              : () {
                  store.tap();
                  store.undo(session);
                },
        ),
        IconButton(
          tooltip: 'Histórico',
          icon: const Icon(Icons.history_rounded),
          onPressed: () => showHistory(context, session),
        ),
        PopupMenuButton<String>(
          tooltip: 'Mais opções',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (v) async {
            if (v == 'names') {
              await renamePlayers(context, session);
            } else if (v == 'restart') {
              final ok = await confirm(context, 'Zerar placar?', 'Os pontos voltam ao início. Dá para desfazer depois.',
                  ok: 'Zerar');
              if (ok) store.restart(session);
            } else if (v == 'end') {
              onEnd?.call();
            } else if (v == 'rules') {
              if (!context.mounted) return;
              showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  content: Text([g.summary, if (g.note != null) g.note!].join('\n\n')),
                  actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fechar'))],
                ),
              );
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'names', child: Text('Editar nomes')),
            const PopupMenuItem(value: 'rules', child: Text('Como pontua')),
            const PopupMenuItem(value: 'restart', child: Text('Zerar placar')),
            if (onEnd != null) const PopupMenuItem(value: 'end', child: Text('Encerrar partida')),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// Mantém a tela acesa enquanto uma partida está aberta (se ativado).
class KeepAwake extends StatefulWidget {
  final Widget child;
  const KeepAwake({super.key, required this.child});

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  bool _on = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final want = StoreScope.of(context).keepAwake;
    if (want != _on) {
      _on = want;
      _set(want);
    }
  }

  void _set(bool v) {
    try {
      if (v) {
        WakelockPlus.enable();
      } else {
        WakelockPlus.disable();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_on) _set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Encerra a partida, volta para o início e oferece "Desfazer" por alguns segundos.
void endAndLeave(BuildContext context, Session s, String result) {
  final store = StoreScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  final wasFinished = s.finished;
  final prevResult = s.result;
  store.finish(s, result);
  Navigator.pop(context);
  messenger.hideCurrentSnackBar();
  final bar = messenger.showSnackBar(SnackBar(
    content: Text('Partida encerrada: $result'),
    duration: const Duration(seconds: 5),
    action: SnackBarAction(
      label: 'Desfazer',
      onPressed: () {
        if (wasFinished && prevResult != null) {
          store.finish(s, prevResult);
        } else {
          store.reopen(s);
        }
      },
    ),
  ));
  // Em versões novas do Flutter, avisos com ação não somem sozinhos: fechamos após 5 s.
  Future.delayed(const Duration(seconds: 5), () {
    try {
      bar.close();
    } catch (_) {}
  });
}
