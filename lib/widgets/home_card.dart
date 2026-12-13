import 'package:flutter/material.dart';

/// White rounded card with a coloured swoosh in the corner, used on Home
/// for the classes, Formulas and the Calculator.
class HomeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  /// Optional small "download all PDFs" icon in the card's top-right.
  final VoidCallback? onDownloadTap;

  /// true  -> icon sits inside a coloured rounded square (Formulas, Calculator)
  /// false -> plain coloured icon (class books)
  final bool iconTile;

  const HomeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.onDownloadTap,
    this.iconTile = false,
  });

  Widget _leadingIcon() {
    if (!iconTile) return Icon(icon, size: 44, color: colors.first);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(icon, color: Colors.white, size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navy = isDark ? cs.onSurface : const Color(0xFF0D1B4C);
    final blue = isDark ? cs.primary : const Color(0xFF1255CC);
    final grey = isDark ? cs.onSurfaceVariant : const Color(0xFF6B7690);
    final radius = BorderRadius.circular(24);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E4DB7).withValues(alpha: isDark ? 0 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: isDark ? cs.surfaceContainerHighest : Colors.white,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _SwooshPainter(colors)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _leadingIcon(),
                        const Spacer(),
                        if (onDownloadTap != null)
                          InkResponse(
                            onTap: onDownloadTap,
                            radius: 22,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.download_for_offline_outlined,
                                size: 24,
                                color: colors.first,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 13, color: grey)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          'Explore',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: blue,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_right_alt_rounded,
                            size: 20, color: blue),
                        const Spacer(),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? cs.primaryContainer
                                : const Color(0xFFE3ECFB),
                          ),
                          child: Icon(Icons.chevron_right_rounded,
                              size: 22, color: navy),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwooshPainter extends CustomPainter {
  final List<Color> colors;
  _SwooshPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.78, 0)
      ..quadraticBezierTo(w * 0.38, h * 0.07, 0, h * 0.27)
      ..close();
    final paint = Paint()
      ..shader = LinearGradient(
        colors: colors,
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ).createShader(Rect.fromLTWH(0, 0, w * 0.78, h * 0.27));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SwooshPainter oldDelegate) => true;
}

/// Faint axes + "a² + b² = c²" doodle behind the Home title.
class MathDoodle extends StatelessWidget {
  const MathDoodle({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 100,
      child: Stack(
        children: const [
          Positioned.fill(child: CustomPaint(painter: _DoodlePainter())),
          Positioned(
            right: 0,
            bottom: 6,
            child: Text(
              'a² + b² = c²',
              style: TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: Color(0xFF8FB0EE),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  const _DoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = const Color(0xFF9DBCF0)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    // vertical axis with arrow head
    canvas.drawLine(Offset(w * 0.38, 0), Offset(w * 0.38, h * 0.8), p);
    canvas.drawLine(Offset(w * 0.38, 0), Offset(w * 0.38 - 5, 9), p);
    canvas.drawLine(Offset(w * 0.38, 0), Offset(w * 0.38 + 5, 9), p);
    // slanted line with arrow head
    final end = Offset(w * 0.95, h * 0.1);
    canvas.drawLine(Offset(0, h * 0.55), end, p);
    canvas.drawLine(end, end + const Offset(-11, 0), p);
    canvas.drawLine(end, end + const Offset(-6, 9), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Blue wave at the bottom of Home with "Math Made Easy".
class HomeFooter extends StatelessWidget {
  const HomeFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 120 + bottom,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _WavePainter())),
          const Positioned(
            left: 0,
            right: 0,
            top: 58,
            child: Center(
              child: Text(
                'Math Made Easy',
                style: TextStyle(
                  fontSize: 26,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            top: 44,
            child: Text(
              '+   −\n÷   ×',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                height: 1.3,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h * 0.30)
      ..cubicTo(w * 0.25, h * 0.02, w * 0.60, h * 0.55, w, h * 0.18)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0B3C9E), Color(0xFF1565C0)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
