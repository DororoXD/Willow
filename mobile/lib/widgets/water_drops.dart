import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Row of 6 water drops: filled in dew blue, empty in moss (Figma home card).
class WaterDrops extends StatelessWidget {
  final int filled;
  final int total;
  final double size;

  const WaterDrops({super.key, required this.filled, this.total = 6, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Icon(
            Icons.water_drop,
            size: size,
            color: i < filled ? WillowColors.dew : WillowColors.moss,
          ),
      ],
    );
  }
}

/// Small rounded label, e.g. the "6 days" streak tag.
class WillowTag extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color background;

  const WillowTag({
    super.key,
    required this.label,
    this.icon,
    this.color = WillowColors.amber,
    this.background = const Color(0x2EE3B36B),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }
}
