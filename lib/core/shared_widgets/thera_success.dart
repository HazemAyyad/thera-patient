import 'dart:async';

import 'package:flutter/material.dart';

import '../localization/patient_strings.dart';
import '../theming/colors.dart';

abstract final class TheraFeedback {
  static OverlayEntry? _current;

  static void success(BuildContext context, {required String message}) {
    _show(context, message: message);
  }

  static void error(BuildContext context, {required String message}) {
    _show(context, message: message, isError: true);
  }

  static void _show(
    BuildContext context, {
    required String message,
    bool isError = false,
  }) {
    dismiss();
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SuccessOverlay(
        message: message,
        isError: isError,
        onDismiss: () {
          if (identical(_current, entry)) dismiss();
        },
        onDisposed: () {
          if (identical(_current, entry)) _current = null;
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    final entry = _current;
    _current = null;
    if (entry == null) return;
    entry.remove();
    entry.dispose();
  }
}

class TheraSuccessCard extends StatelessWidget {
  const TheraSuccessCard({super.key, required this.message, this.onDismiss});

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) =>
      TheraFeedbackCard(message: message, onDismiss: onDismiss);
}

class TheraFeedbackCard extends StatelessWidget {
  const TheraFeedbackCard({
    super.key,
    required this.message,
    this.onDismiss,
    this.isError = false,
  });
  final String message;
  final VoidCallback? onDismiss;
  final bool isError;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      key: ValueKey(isError ? 'thera_error_card' : 'thera_success_card'),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isError ? const Color(0xfff1d6de) : const Color(0xffd8eae4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isError
                    ? const Color(0xffffedf1)
                    : const Color(0xffe9f7f2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isError ? Icons.error_outline_rounded : Icons.check_rounded,
                color: isError ? AppColors.danger : AppColors.success,
                size: 27,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (isError ? 'تعذّر إتمام العملية' : 'تم بنجاح').tr(context),
                    style: const TextStyle(
                      fontFamily: 'Almarai',
                      color: AppColors.navy,
                      fontSize: 15,
                      height: 1.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: const TextStyle(
                      fontFamily: 'Almarai',
                      color: Color(0xff515f80),
                      fontSize: 13,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  key: ValueKey(isError ? 'dismiss_error' : 'dismiss_success'),
                  tooltip: 'إغلاق'.tr(context),
                  onPressed: onDismiss,
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _SuccessOverlay extends StatefulWidget {
  const _SuccessOverlay({
    required this.message,
    required this.isError,
    required this.onDismiss,
    required this.onDisposed,
  });
  final String message;
  final bool isError;
  final VoidCallback onDismiss;
  final VoidCallback onDisposed;

  @override
  State<_SuccessOverlay> createState() => _SuccessOverlayState();
}

class _SuccessOverlayState extends State<_SuccessOverlay> {
  Timer? timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    timer?.cancel();
    timer = Timer(
      Duration(
        seconds: MediaQuery.of(context).accessibleNavigation || widget.isError
            ? 8
            : 4,
      ),
      widget.onDismiss,
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.of(context).padding.top + 12,
    left: 16,
    right: 16,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(
            milliseconds: MediaQuery.of(context).disableAnimations ? 0 : 200,
          ),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, -8 * (1 - value)),
              child: child,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18243b72),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: widget.isError
                ? TheraFeedbackCard(
                    message: widget.message,
                    isError: true,
                    onDismiss: widget.onDismiss,
                  )
                : TheraSuccessCard(
                    message: widget.message,
                    onDismiss: widget.onDismiss,
                  ),
          ),
        ),
      ),
    ),
  );
}
