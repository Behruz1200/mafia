import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'meme_deck_text.dart';
import 'meme_text.dart';

/// Body colours of the meme faces, picked by card.
const _skins = [
  Color(0xFFFFD34D),
  Color(0xFF7FE0B5),
  Color(0xFFFF9BC0),
  Color(0xFF8FC8FF),
  Color(0xFFC7A8FF),
  Color(0xFFFFAA5C),
];

/// Card backgrounds: centre colour, edge colour.
const _backs = [
  (Color(0xFF6C2BD9), Color(0xFF2A0E5C)),
  (Color(0xFFFF3B5C), Color(0xFF5A0F2E)),
  (Color(0xFF18B9C7), Color(0xFF123A6E)),
  (Color(0xFFFFB547), Color(0xFF7A2E12)),
  (Color(0xFF3E8F5A), Color(0xFF0F2E2A)),
  (Color(0xFFB0408F), Color(0xFF2E0E3A)),
  (Color(0xFF3F63D1), Color(0xFF14123E)),
  (Color(0xFFD0682A), Color(0xFF3A1020)),
];

int _indexOf(String cardId) {
  final i = MemeDeck.cards.indexOf(cardId);
  return i < 0 ? 0 : i;
}

/// One meme card: our own cartoon face on a neon card, with a caption.
/// [selected] lifts it with a gold glow; [dimmed] greys it out (your own
/// card while voting).
class MemeCard extends StatelessWidget {
  const MemeCard({
    super.key,
    required this.cardId,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
    this.badge,
    this.badgeColor = Palette.lavender,
  });

  final String cardId;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  /// A small label over the top edge, e.g. "Your card".
  final String? badge;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final i = _indexOf(cardId);
    final (a, b) = _backs[i % _backs.length];
    final caption = MemeText.of(context).caption(cardId).toUpperCase();
    final card = AspectRatio(
      aspectRatio: 3 / 4,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(w * 0.13),
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 0.95,
                colors: [a, b],
              ),
              border: Border.all(
                color: selected
                    ? Palette.gold
                    : Colors.white.withValues(alpha: 0.18),
                width: selected ? 3 : 1.5,
              ),
              boxShadow: [
                if (selected)
                  BoxShadow(
                    color: Palette.gold.withValues(alpha: 0.75),
                    blurRadius: 22,
                  )
                else
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(w * 0.13),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const CustomPaint(painter: _Stripes()),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      w * 0.07,
                      w * 0.08,
                      w * 0.07,
                      w * 0.04,
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 104 / 96,
                              child: MemeFace(cardId: cardId),
                            ),
                          ),
                        ),
                        _Caption(text: caption, width: w),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    Widget out = AnimatedScale(
      scale: selected ? 1.04 : 1,
      duration: const Duration(milliseconds: 160),
      child: AnimatedOpacity(
        opacity: dimmed ? 0.5 : 1,
        duration: const Duration(milliseconds: 160),
        child: card,
      ),
    );
    if (onTap != null) {
      out = Semantics(
        button: true,
        selected: selected,
        label: caption,
        child: GestureDetector(onTap: onTap, child: out),
      );
    }
    final badge = this.badge;
    if (badge == null) return out;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        out,
        Positioned(
          top: -9,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                color: Palette.background,
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The caption in bold white capitals with a black outline.
class _Caption extends StatelessWidget {
  const _Caption({required this.text, required this.width});

  final String text;
  final double width;

  @override
  Widget build(BuildContext context) {
    // Small enough that the longest word fits on one line (Unbounded
    // capitals, Cyrillic ones most of all, are nearly as wide as the font
    // size), so no word breaks in the middle.
    final longest = text
        .split(' ')
        .fold<int>(1, (a, w) => w.length > a ? w.length : a);
    final size = [
      width * (text.length > 13 ? 0.085 : 0.105),
      width * 0.78 / (longest * 0.95),
    ].reduce((a, b) => a < b ? a : b).clamp(6.0, 22.0);
    TextStyle style(Paint? fg) => TextStyle(
      fontFamily: Palette.display,
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1.12,
      foreground: fg,
      color: fg == null ? Colors.white : null,
    );
    return SizedBox(
      height: size * 2.5,
      child: Center(
        child: Stack(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: style(
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * 0.28
                  ..strokeJoin = StrokeJoin.round
                  ..color = Colors.black,
              ),
            ),
            Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: style(null),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stripes extends CustomPainter {
  const _Stripes();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 2;
    final step = size.width / 9;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height * 0.47, 0),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes old) => false;
}

/// The cartoon face of one card, drawn in code (no images).
class MemeFace extends StatelessWidget {
  const MemeFace({super.key, required this.cardId});

  final String cardId;

  @override
  Widget build(BuildContext context) {
    final spec = memeCards[cardId];
    if (spec == null) return const SizedBox.shrink();
    return CustomPaint(
      painter: _FacePainter(spec, _skins[_indexOf(cardId) % _skins.length]),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.spec, this.skin);

  final MemeCardSpec spec;
  final Color skin;

  static const _line = Color(0xFF1A0F2E);
  static const _pink = Color(0xFFFF6B8A);
  static const _tear = Color(0xFF7FD8FF);

  Paint _stroke(double w, [Color c = _line]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;
  Paint _fill(Color c) => Paint()..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 104 x 96 grid, like the mockups.
    final s = size.width / 104;
    canvas
      ..save()
      ..scale(s)
      ..translate(2, 2);
    final dark = Color.lerp(skin, Colors.black, 0.28)!;

    // Drop shadow, body, chin shade, shine.
    final body = Path()
      ..moveTo(50, 14)
      ..cubicTo(74, 14, 88, 30, 88, 54)
      ..cubicTo(88, 78, 72, 90, 50, 90)
      ..cubicTo(28, 90, 12, 78, 12, 54)
      ..cubicTo(12, 30, 26, 14, 50, 14)
      ..close();
    canvas
      ..drawPath(
        body.shift(const Offset(0, 4)),
        _fill(Colors.black.withValues(alpha: 0.35)),
      )
      ..drawPath(body, _fill(skin))
      ..drawPath(
        Path()
          ..moveTo(22, 66)
          ..cubicTo(26, 80, 38, 87, 50, 87)
          ..cubicTo(62, 87, 74, 80, 78, 66)
          ..cubicTo(70, 76, 60, 80, 50, 80)
          ..cubicTo(40, 80, 30, 76, 22, 66)
          ..close(),
        _fill(dark.withValues(alpha: 0.35)),
      )
      ..drawPath(body, _stroke(3.2));
    canvas
      ..save()
      ..translate(34, 28)
      ..rotate(-25 * math.pi / 180)
      ..drawOval(
        const Rect.fromLTWH(-9, -5, 18, 10),
        _fill(Colors.white.withValues(alpha: 0.45)),
      )
      ..restore();

    if (spec.eyes == 'shades') {
      canvas.drawPath(
        Path()
          ..moveTo(22, 42)
          ..lineTo(78, 42)
          ..lineTo(76, 46)
          ..quadraticBezierTo(74, 58, 62, 58)
          ..quadraticBezierTo(53, 58, 51, 48)
          ..lineTo(49, 48)
          ..quadraticBezierTo(47, 58, 38, 58)
          ..quadraticBezierTo(26, 58, 24, 46)
          ..close(),
        _fill(_line),
      );
      final shine = _stroke(2.4, Colors.white.withValues(alpha: 0.7));
      canvas
        ..drawLine(const Offset(28, 46), const Offset(36, 46), shine)
        ..drawLine(const Offset(56, 46), const Offset(64, 46), shine);
    } else {
      _eye(canvas, 36, 48);
      _eye(canvas, 64, 48);
    }
    _brows(canvas);
    _mouth(canvas, 69);
    _extra(canvas);
    canvas.restore();
  }

  void _eye(Canvas c, double x, double y) {
    switch (spec.eyes) {
      case 'dot':
        c
          ..drawCircle(Offset(x, y), 5, _fill(_line))
          ..drawCircle(Offset(x + 1.6, y - 1.8), 1.6, _fill(Colors.white));
      case 'wide':
        c
          ..drawCircle(Offset(x, y), 9.5, _fill(Colors.white))
          ..drawCircle(Offset(x, y), 9.5, _stroke(2.6))
          ..drawCircle(Offset(x, y + 1), 3.6, _fill(_line));
      case 'side':
        final r = Rect.fromCenter(center: Offset(x, y), width: 18, height: 13);
        c
          ..drawOval(r, _fill(Colors.white))
          ..drawOval(r, _stroke(2.6))
          ..drawCircle(Offset(x + 4.5, y + 1), 3.4, _fill(_line));
      case 'happy':
        c.drawPath(
          Path()
            ..moveTo(x - 7, y + 3)
            ..quadraticBezierTo(x, y - 7, x + 7, y + 3),
          _stroke(3.4),
        );
      case 'closed':
        c.drawPath(
          Path()
            ..moveTo(x - 7, y)
            ..quadraticBezierTo(x, y + 6, x + 7, y),
          _stroke(3.4),
        );
      case 'x':
        final p = _stroke(3.6);
        c
          ..drawLine(Offset(x - 5.5, y - 5.5), Offset(x + 5.5, y + 5.5), p)
          ..drawLine(Offset(x + 5.5, y - 5.5), Offset(x - 5.5, y + 5.5), p);
      case 'star':
        final star = Path();
        for (var k = 0; k < 10; k++) {
          final a = math.pi / 5 * k - math.pi / 2;
          final r = k.isOdd ? 4.0 : 9.5;
          final pt = Offset(x + r * math.cos(a), y + r * math.sin(a));
          k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        c
          ..drawPath(star, _fill(Palette.gold))
          ..drawPath(star, _stroke(2.2));
      case 'half':
        c
          ..drawCircle(Offset(x, y), 8, _fill(Colors.white))
          ..drawCircle(Offset(x, y), 8, _stroke(2.6))
          ..drawCircle(Offset(x, y + 2.5), 3.4, _fill(_line));
        final lid = Path()
          ..moveTo(x - 9.3, y)
          ..arcToPoint(Offset(x + 9.3, y), radius: const Radius.circular(9.3))
          ..close();
        c
          ..drawPath(lid, _fill(skin))
          ..drawPath(lid, _stroke(2.6));
      case 'heart':
        final h = Path()
          ..moveTo(x, y + 7)
          ..cubicTo(x - 12, y - 1, x - 7, y - 10, x, y - 4)
          ..cubicTo(x + 7, y - 10, x + 12, y - 1, x, y + 7)
          ..close();
        c
          ..drawPath(h, _fill(Palette.accent))
          ..drawPath(h, _stroke(2.2));
    }
  }

  void _brows(Canvas c) {
    final by = spec.eyes == 'wide' ? 33.0 : 36.0;
    switch (spec.brows) {
      case 'angry':
        final p = _stroke(3.6);
        c
          ..drawLine(Offset(26, by - 3), Offset(43, by + 3), p)
          ..drawLine(Offset(74, by - 3), Offset(57, by + 3), p);
      case 'worried':
        final p = _stroke(3.4);
        c
          ..drawLine(Offset(27, by + 3), Offset(42, by - 3), p)
          ..drawLine(Offset(73, by + 3), Offset(58, by - 3), p);
      case 'raised':
        final p = _stroke(3.4);
        c
          ..drawPath(
            Path()
              ..moveTo(27, by)
              ..quadraticBezierTo(35, by - 3, 43, by),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(57, by - 6)
              ..quadraticBezierTo(65, by - 11, 73, by - 5),
            p,
          );
    }
  }

  void _mouth(Canvas c, double my) {
    switch (spec.mouth) {
      case 'smile':
        c.drawPath(
          Path()
            ..moveTo(38, my - 2)
            ..quadraticBezierTo(50, my + 9, 62, my - 2),
          _stroke(3.4),
        );
      case 'grin':
        c
          ..drawPath(
            Path()
              ..moveTo(33, my - 5)
              ..lineTo(67, my - 5)
              ..quadraticBezierTo(66, my + 12, 50, my + 12)
              ..quadraticBezierTo(34, my + 12, 33, my - 5)
              ..close(),
            _fill(_line),
          )
          ..drawPath(
            Path()
              ..moveTo(36, my - 4)
              ..lineTo(64, my - 4)
              ..lineTo(63, my + 1)
              ..lineTo(37, my + 1)
              ..close(),
            _fill(Colors.white),
          )
          ..drawPath(
            Path()
              ..moveTo(42, my + 8)
              ..quadraticBezierTo(50, my + 3, 58, my + 8)
              ..quadraticBezierTo(50, my + 12, 42, my + 8)
              ..close(),
            _fill(_pink),
          );
      case 'flat':
        c.drawLine(Offset(40, my), Offset(60, my), _stroke(3.6));
      case 'o':
        c.drawOval(
          Rect.fromCenter(center: Offset(50, my + 1), width: 11, height: 14),
          _fill(_line),
        );
      case 'frown':
        c.drawPath(
          Path()
            ..moveTo(38, my + 5)
            ..quadraticBezierTo(50, my - 5, 62, my + 5),
          _stroke(3.4),
        );
      case 'wavy':
        c.drawPath(
          Path()
            ..moveTo(36, my)
            ..quadraticBezierTo(40, my - 4, 43, my)
            ..quadraticBezierTo(46.5, my + 4, 50, my)
            ..quadraticBezierTo(53.5, my - 4, 57, my)
            ..quadraticBezierTo(60.5, my + 4, 64, my),
          _stroke(3.2),
        );
      case 'smirk':
        c.drawPath(
          Path()
            ..moveTo(40, my + 2)
            ..quadraticBezierTo(53, my + 5, 62, my - 5),
          _stroke(3.4),
        );
      case 'tongue':
        final t = Path()
          ..moveTo(49, my + 2)
          ..quadraticBezierTo(49, my + 13, 55, my + 12)
          ..quadraticBezierTo(60, my + 11, 58, my + 1)
          ..close();
        c
          ..drawPath(
            Path()
              ..moveTo(38, my - 2)
              ..quadraticBezierTo(50, my + 7, 62, my - 2),
            _stroke(3.4),
          )
          ..drawPath(t, _fill(_pink))
          ..drawPath(t, _stroke(2.4));
      case 'scream':
        c
          ..drawPath(
            Path()
              ..moveTo(41, my - 4)
              ..quadraticBezierTo(50, my - 8, 59, my - 4)
              ..quadraticBezierTo(62, my + 14, 50, my + 15)
              ..quadraticBezierTo(38, my + 14, 41, my - 4)
              ..close(),
            _fill(_line),
          )
          ..drawPath(
            Path()
              ..moveTo(45, my + 11)
              ..quadraticBezierTo(50, my + 7, 55, my + 11)
              ..quadraticBezierTo(50, my + 14, 45, my + 11)
              ..close(),
            _fill(_pink),
          );
    }
  }

  void _extra(Canvas c) {
    switch (spec.extra) {
      case 'sweat':
        final d = Path()
          ..moveTo(82, 22)
          ..quadraticBezierTo(88, 32, 85, 36)
          ..quadraticBezierTo(81, 39, 78, 35)
          ..quadraticBezierTo(77, 30, 82, 22)
          ..close();
        c
          ..drawPath(d, _fill(_tear))
          ..drawPath(d, _stroke(2.2));
      case 'tears':
        final p = _stroke(4.5, _tear);
        c
          ..drawPath(
            Path()
              ..moveTo(33, 55)
              ..quadraticBezierTo(31, 66, 33, 76),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(67, 55)
              ..quadraticBezierTo(69, 66, 67, 76),
            p,
          );
      case 'blush':
        final p = _fill(_pink.withValues(alpha: 0.55));
        c
          ..drawOval(
            Rect.fromCenter(center: const Offset(27, 60), width: 14, height: 8),
            p,
          )
          ..drawOval(
            Rect.fromCenter(center: const Offset(73, 60), width: 14, height: 8),
            p,
          );
      case 'steam':
        final p = _stroke(3, Colors.white.withValues(alpha: 0.85));
        for (final (x, dir) in [(14.0, -1.0), (86.0, 1.0)]) {
          c.drawPath(
            Path()
              ..moveTo(x, 18)
              ..relativeQuadraticBezierTo(6 * dir, -6, 0, -10)
              ..relativeQuadraticBezierTo(-6 * dir, -4, -2 * dir, -10),
            p,
          );
        }
      case 'zzz':
        _letter(c, 'z', const Offset(76, 6), 13, Colors.white);
        _letter(
          c,
          'z',
          const Offset(85, -1),
          9,
          Colors.white.withValues(alpha: 0.8),
        );
      case 'sparkle':
        _spark(c, const Offset(86, 20), 8, Palette.gold);
        _spark(c, const Offset(12, 30), 5.5, Colors.white);
      case 'question':
        _letter(c, '?', const Offset(78, 2), 18, Palette.gold);
        _letter(
          c,
          '?',
          const Offset(10, 13),
          12,
          Colors.white.withValues(alpha: 0.85),
        );
    }
  }

  void _spark(Canvas c, Offset o, double r, Color color) {
    final k = r * 0.25;
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy - r)
        ..lineTo(o.dx + k, o.dy - k)
        ..lineTo(o.dx + r, o.dy)
        ..lineTo(o.dx + k, o.dy + k)
        ..lineTo(o.dx, o.dy + r)
        ..lineTo(o.dx - k, o.dy + k)
        ..lineTo(o.dx - r, o.dy)
        ..lineTo(o.dx - k, o.dy - k)
        ..close(),
      _fill(color),
    );
  }

  void _letter(Canvas c, String s, Offset at, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: Palette.display,
          fontWeight: FontWeight.w800,
          fontSize: size,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.spec != spec || old.skin != skin;
}
