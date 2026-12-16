import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SectionCard({super.key, this.title, required this.child, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium)),
                      if (trailing != null) trailing!,
                    ],
                  ),
                ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class RiskPill extends StatelessWidget {
  final String? level;
  final String label;
  const RiskPill({super.key, required this.level, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = WillowColors.forRisk(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class AsyncView<T> extends StatelessWidget {
  final AsyncSnapshot<T> snapshot;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  const AsyncView({super.key, required this.snapshot, required this.builder, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(snapshot.error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    return builder(snapshot.data as T);
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final Color background;
  final Color foreground;
  final String? tooltip;

  const RoundIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 40,
    this.background = const Color(0xCCFFFFFF),
    this.foreground = WillowColors.forest,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: background,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: foreground, size: size * 0.5),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class WillowBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const WillowBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: RoundIconButton(
        icon: Icons.arrow_back_rounded,
        size: 38,
        tooltip: 'Back',
        onPressed: onPressed ?? () => Navigator.maybePop(context),
      ),
    );
  }
}

class WaterButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const WaterButton({super.key, required this.label, this.busy = false, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Icon(Icons.water_drop_outlined, size: 20),
      label: Text(label),
    );
  }
}

class PriorityTag extends StatelessWidget {
  final String priority;
  const PriorityTag({super.key, required this.priority});

  static Color colorFor(String priority) => switch (priority) {
        'high' => WillowColors.rose,
        'medium' => WillowColors.amber,
        _ => WillowColors.moss,
      };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(8)),
      child: Text(priority, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}
class FillScrollView extends StatelessWidget {
  final EdgeInsets padding;
  final Widget child;
  const FillScrollView({super.key, this.padding = EdgeInsets.zero, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - padding.vertical)),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}
