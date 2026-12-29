import 'package:flutter/material.dart';

import '../theme.dart';

/// Ícones genéricos dos jogos.
///
/// Nada de logos, caixas ou personagens oficiais (marca registrada/direito
/// autoral). Usamos só:
/// - ícones Material (licença Apache 2.0, livres para uso comercial);
/// - naipes de baralho desenhados aqui (símbolos de domínio público);
/// - números curtos escritos na fonte do app.
enum Suit { spade, heart, diamond, club }

class _Spec {
  final IconData? icon;
  final Suit? suit;
  final String? text;
  const _Spec({this.icon, this.suit, this.text});
}

const Map<String, _Spec> _specs = {
  // baralho
  'truco_paulista': _Spec(suit: Suit.club),
  'truco_mineiro': _Spec(suit: Suit.diamond),
  'truco_rioplatense': _Spec(suit: Suit.spade),
  'buraco': _Spec(icon: Icons.layers_outlined),
  'canastra': _Spec(icon: Icons.style_outlined),
  'tranca': _Spec(icon: Icons.lock_outline_rounded),
  'biriba': _Spec(icon: Icons.view_carousel_outlined),
  'pife': _Spec(icon: Icons.toll_outlined),
  'cacheta': _Spec(icon: Icons.view_day_outlined),
  'sueca': _Spec(icon: Icons.flag_outlined),
  'escova': _Spec(icon: Icons.cleaning_services_outlined),
  'fodinha': _Spec(icon: Icons.favorite_border_rounded),
  'rouba_monte': _Spec(icon: Icons.back_hand_outlined),
  'copas': _Spec(suit: Suit.heart),
  'espadas': _Spec(suit: Suit.spade),
  'poquer': _Spec(icon: Icons.payments_outlined),
  'vinte_e_um': _Spec(text: '21'),
  'gin_rummy': _Spec(icon: Icons.local_bar_outlined),
  'cribbage': _Spec(icon: Icons.linear_scale_rounded),
  'bridge': _Spec(icon: Icons.handshake_outlined),
  'chinchon': _Spec(text: '−10'),
  // cartas e TCG
  'uno': _Spec(text: '+4'),
  'phase10': _Spec(text: '10'),
  'skipbo': _Spec(icon: Icons.stairs_outlined),
  'sushi_go': _Spec(icon: Icons.set_meal_outlined),
  'love_letter': _Spec(icon: Icons.mail_outline_rounded),
  'coup': _Spec(icon: Icons.theater_comedy_outlined),
  'munchkin': _Spec(icon: Icons.shield_outlined),
  'magic': _Spec(icon: Icons.auto_awesome_outlined),
  'pokemon': _Spec(icon: Icons.bolt_outlined),
  'yugioh': _Spec(icon: Icons.local_fire_department_outlined),
  'lorcana': _Spec(icon: Icons.auto_stories_outlined),
  // tabuleiro
  'catan': _Spec(icon: Icons.hexagon_outlined),
  'ticket_to_ride': _Spec(icon: Icons.train_outlined),
  'carcassonne': _Spec(icon: Icons.castle_outlined),
  'wingspan': _Spec(icon: Icons.egg_outlined),
  'azul': _Spec(icon: Icons.grid_view_rounded),
  'seven_wonders': _Spec(icon: Icons.account_balance_outlined),
  'splendor': _Spec(icon: Icons.diamond_outlined),
  'dixit': _Spec(icon: Icons.palette_outlined),
  'scrabble': _Spec(icon: Icons.abc_rounded),
  'banco_imobiliario': _Spec(icon: Icons.home_work_outlined),
  'cascadia': _Spec(icon: Icons.forest_outlined),
  'qwirkle': _Spec(icon: Icons.category_outlined),
  // dados, dominó e outros
  'yahtzee': _Spec(icon: Icons.casino_outlined),
  'general_bozo': _Spec(icon: Icons.casino_outlined),
  'generala': _Spec(icon: Icons.casino_outlined),
  'farkle': _Spec(icon: Icons.casino_outlined),
  'domino': _Spec(icon: Icons.view_agenda_outlined),
  'stop': _Spec(icon: Icons.text_fields_rounded),
  // livres
  'livre_rodadas': _Spec(icon: Icons.edit_note_rounded),
  'livre_contador': _Spec(icon: Icons.exposure_plus_1_rounded),
  'livre_duelo': _Spec(icon: Icons.compare_arrows_rounded),
};

class GameIcon extends StatelessWidget {
  final String gameId;
  final double size;
  final Color color;
  final Color background;

  const GameIcon(
    this.gameId, {
    super.key,
    this.size = 44,
    this.color = AppColors.accent,
    this.background = AppColors.soft,
  });

  @override
  Widget build(BuildContext context) {
    final spec = _specs[gameId] ?? const _Spec(icon: Icons.sports_esports_outlined);
    final inner = size * 0.55;
    Widget child;
    if (spec.suit != null) {
      child = CustomPaint(size: Size.square(inner), painter: SuitPainter(spec.suit!, color));
    } else if (spec.text != null) {
      child = Text(
        spec.text!,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: size * (spec.text!.length > 2 ? 0.3 : 0.38),
          fontWeight: FontWeight.w700,
          color: color,
          height: 1,
        ),
      );
    } else {
      child = Icon(spec.icon, size: inner, color: color);
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.28)),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Desenha os quatro naipes com formas simples.
class SuitPainter extends CustomPainter {
  final Suit suit;
  final Color color;
  SuitPainter(this.suit, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    Path heart(double top, double bottom) {
      final mid = top + (bottom - top) * 0.32;
      return Path()
        ..moveTo(w / 2, bottom)
        ..cubicTo(w * 0.05, top + (bottom - top) * 0.62, w * -0.02, top, w * 0.27, top)
        ..cubicTo(w * 0.40, top, w * 0.48, top + (bottom - top) * 0.12, w / 2, mid)
        ..cubicTo(w * 0.52, top + (bottom - top) * 0.12, w * 0.60, top, w * 0.73, top)
        ..cubicTo(w * 1.02, top, w * 0.95, top + (bottom - top) * 0.62, w / 2, bottom)
        ..close();
    }

    Path stem() => Path()
      ..moveTo(w / 2, h * 0.55)
      ..lineTo(w * 0.66, h)
      ..lineTo(w * 0.34, h)
      ..close();

    switch (suit) {
      case Suit.heart:
        canvas.drawPath(heart(h * 0.08, h * 0.95), p);
        break;
      case Suit.diamond:
        canvas.drawPath(
          Path()
            ..moveTo(w / 2, 0)
            ..lineTo(w * 0.9, h / 2)
            ..lineTo(w / 2, h)
            ..lineTo(w * 0.1, h / 2)
            ..close(),
          p,
        );
        break;
      case Suit.spade:
        // coração invertido + haste
        canvas.save();
        canvas.translate(0, h * 0.82);
        canvas.scale(1, -1);
        canvas.drawPath(heart(0, h * 0.82), p);
        canvas.restore();
        canvas.drawPath(stem(), p);
        break;
      case Suit.club:
        final r = w * 0.2;
        canvas.drawCircle(Offset(w / 2, h * 0.24), r, p);
        canvas.drawCircle(Offset(w * 0.28, h * 0.55), r, p);
        canvas.drawCircle(Offset(w * 0.72, h * 0.55), r, p);
        canvas.drawCircle(Offset(w / 2, h * 0.5), r * 0.7, p);
        canvas.drawPath(stem(), p);
        break;
    }
  }

  @override
  bool shouldRepaint(SuitPainter old) => old.suit != suit || old.color != color;
}
