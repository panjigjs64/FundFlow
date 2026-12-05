import 'package:flutter/material.dart';

/// Ikon dalam kotak membulat berwarna lembut. Gaya standar ikon FundFlow.
class AppIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;
  final double radius;

  const AppIconBox({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconSize,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: color, size: iconSize ?? size * 0.5),
    );
  }
}
