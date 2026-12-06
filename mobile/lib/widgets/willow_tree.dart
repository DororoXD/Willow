import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class WillowTree extends StatelessWidget {
  final int stage;
  final double leafHealth;
  final double height;

  const WillowTree({super.key, required this.stage, this.leafHealth = 1, this.height = 200});

  static const _stages = [
    'assets/tree/stage0.svg',
    'assets/tree/stage1.svg',
    'assets/tree/stage2.svg',
    'assets/tree/stage3.svg',
    'assets/tree/stage4.svg',
    'assets/tree/stage5.svg',
  ];

  @override
  Widget build(BuildContext context) {
    final tree = SvgPicture.asset(
      _stages[stage.clamp(0, _stages.length - 1)],
      height: height,
      fit: BoxFit.contain,
    );
    if (leafHealth >= 1) return Center(child: tree);
    final dry = (1 - leafHealth).clamp(0.0, 1.0);
    return Center(
      child: Opacity(
        opacity: 1 - dry * 0.25,
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(const Color(0xFFB9B37A).withValues(alpha: dry * 0.6), BlendMode.srcATop),
          child: tree,
        ),
      ),
    );
  }
}