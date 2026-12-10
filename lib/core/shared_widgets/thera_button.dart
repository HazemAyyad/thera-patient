import 'package:flutter/material.dart';

class TheraButton extends StatelessWidget {
  const TheraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: busy
          ? const SizedBox.square(
              key: ValueKey('loading'),
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(label),
              ],
            ),
    );

    if (secondary) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(onPressed: busy ? null : onPressed, child: child),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton(onPressed: busy ? null : onPressed, child: child),
    );
  }
}
