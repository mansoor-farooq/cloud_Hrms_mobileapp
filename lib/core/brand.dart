import 'package:flutter/material.dart';

/// The c2eHRMS mark is intentionally vector-painted so it stays crisp on
/// Android, iOS, splash screens and high-density displays without another
/// runtime dependency.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.showWordmark = false});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BrandMarkPainter()),
    );
    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Text.rich(
          TextSpan(
            text: 'c2e',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
            ),
            children: const [
              TextSpan(
                text: 'HRMS',
                style: TextStyle(color: Color(0xFF18253A), letterSpacing: -0.8),
              ),
            ],
          ),
          style: TextStyle(fontSize: size * .34),
        ),
      ],
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide * .46;
    final ring = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFB99147), Color(0xFFE3C47D), Color(0xFF8C682D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawCircle(center, radius, ring);

    final inner = Paint()..color = const Color(0xFF18253A);
    canvas.drawCircle(center, radius * .84, inner);

    final stroke = Paint()
      ..color = const Color(0xFFF4E5BB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * .27, size.height * .64)
      ..lineTo(size.width * .39, size.height * .36)
      ..lineTo(size.width * .50, size.height * .60)
      ..lineTo(size.width * .62, size.height * .36)
      ..lineTo(size.width * .73, size.height * .64);
    canvas.drawPath(path, stroke);
    canvas.drawLine(
      Offset(size.width * .35, size.height * .73),
      Offset(size.width * .65, size.height * .73),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PremiumCard extends StatelessWidget {
  const PremiumCard({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(18),
        child: child,
      ),
    );
    return onTap == null ? card : InkWell(onTap: onTap, child: card);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withOpacity(.11),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: TextStyle(
            color: tone,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: .3,
          ),
        ),
      ),
    );
  }
}
