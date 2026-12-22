import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';

/// A tappable paper ticket with a coloured stub torn along a dashed line.
class Ticket extends StatelessWidget {
  static const double _stubWidth = 88;

  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const Ticket({
    super.key,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: ClipPath(
        clipper: const _TicketClipper(_stubWidth),
        child: Material(
          color: AppColors.paper,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: _stubWidth,
                    color: color,
                    child: Icon(icon, size: 36, color: AppColors.paper),
                  ),
                  Expanded(
                    child: CustomPaint(
                      painter: const _PerforationPainter(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: text.headlineSmall),
                            const SizedBox(height: 4),
                            Text(subtitle,
                                style: text.bodyMedium!
                                    .copyWith(color: AppColors.inkSoft)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  final double stubWidth;
  const _TicketClipper(this.stubWidth);

  @override
  Path getClip(Size size) {
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(18)));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(stubWidth, 0), radius: 10))
      ..addOval(
          Rect.fromCircle(center: Offset(stubWidth, size.height), radius: 10));
    return Path.combine(PathOperation.difference, body, notches);
  }

  @override
  bool shouldReclip(_TicketClipper old) => old.stubWidth != stubWidth;
}

class _PerforationPainter extends CustomPainter {
  const _PerforationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.paper
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (double y = 18; y < size.height - 14; y += 11) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 3), paint);
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) => false;
}
