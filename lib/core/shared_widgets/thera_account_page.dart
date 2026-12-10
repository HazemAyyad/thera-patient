import 'package:flutter/material.dart';

import '../localization/patient_strings.dart';
import 'thera_design_icon.dart';
import 'thera_states.dart';

const accountInk = Color(0xff102047);
const accountMuted = Color(0xff515f80);
const accountLine = Color(0xffe0e5f4);
const accountBlue = Color(0xff2354bd);

class TheraAccountPage extends StatelessWidget {
  const TheraAccountPage({
    super.key,
    required this.title,
    required this.children,
    this.busy = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.onBack,
  });
  final String title;
  final List<Widget> children;
  final bool busy;
  final String? error;
  final VoidCallback? onRetry;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: accountLine),
    );
    final theme = Theme.of(context).copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        errorMaxLines: 3,
      ),
      textTheme: Theme.of(
        context,
      ).textTheme.apply(bodyColor: accountInk, displayColor: accountInk),
    );
    Widget list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: BackButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: accountLine),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: busy
                    ? null
                    : onBack ?? () => Navigator.maybePop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title.tr(context),
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 19),
        if (busy) ...[
          const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: 17),
        ],
        if (error != null) ...[
          TheraMessage(message: error!),
          if (onRetry != null)
            TextButton.icon(
              onPressed: busy ? null : onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text('إعادة المحاولة'.tr(context)),
            ),
          const SizedBox(height: 17),
        ],
        for (final child in children) ...[child, const SizedBox(height: 17)],
      ],
    );
    if (onRefresh != null) {
      list = RefreshIndicator(onRefresh: onRefresh!, child: list);
    }
    return PopScope(
      canPop: !busy && onBack == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !busy) onBack?.call();
      },
      child: Scaffold(
        backgroundColor: const Color(0xfff5f7ff),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Theme(data: theme, child: list),
            ),
          ),
        ),
      ),
    );
  }
}

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: accountLine),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08243782),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class AccountLink extends StatelessWidget {
  const AccountLink({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.fontSize = 13,
  });
  final String title, icon;
  final String? subtitle;
  final double fontSize;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: accountLine)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            TheraDesignIcon(icon, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.tr(context),
                    style: TextStyle(
                      fontSize: fontSize,
                      height: 1.7,
                      color: accountInk,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!.tr(context),
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.7,
                        color: accountMuted,
                      ),
                    ),
                ],
              ),
            ),
            TheraDesignIcon(
              Directionality.of(context) == TextDirection.rtl
                  ? 'chevron-left'
                  : 'chevron-right',
              size: 16,
              color: accountMuted,
            ),
          ],
        ),
      ),
    ),
  );
}

class AccountButton extends StatelessWidget {
  const AccountButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
    this.danger = false,
    this.busy = false,
    this.icon,
  });
  final String label;
  final String? icon;
  final VoidCallback? onPressed;
  final bool secondary, danger, busy;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null || busy ? 0.55 : 1,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: secondary || danger
            ? null
            : const [
                BoxShadow(
                  color: Color(0x25263fac),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
        gradient: secondary || danger
            ? null
            : const LinearGradient(
                colors: [Color(0xff2451d7), Color(0xff5b39bf)],
              ),
        color: danger
            ? const Color(0xfffff2f3)
            : secondary
            ? Colors.white
            : null,
        border: secondary || danger
            ? Border.all(color: danger ? const Color(0xffd88b98) : accountLine)
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 49),
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 49),
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: danger
                ? const Color(0xffb52c48)
                : secondary
                ? const Color(0xff25439b)
                : Colors.white,
            textStyle: const TextStyle(
              fontFamily: 'Almarai',
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      TheraDesignIcon(icon!, size: 19, color: Colors.white),
                      const SizedBox(width: 9),
                    ],
                    Text(label.tr(context)),
                  ],
                ),
        ),
      ),
    ),
  );
}

class AccountNote extends StatelessWidget {
  const AccountNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xffeaf0fe),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TheraDesignIcon('info', size: 17),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text.tr(context),
            style: const TextStyle(
              fontSize: 11,
              height: 1.8,
              color: accountBlue,
            ),
          ),
        ),
      ],
    ),
  );
}

class AccountBadge extends StatelessWidget {
  const AccountBadge(
    this.text, {
    super.key,
    this.warning = false,
    this.blue = false,
  });
  final String text;
  final bool warning;
  final bool blue;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: blue
          ? const Color(0xffeaf0fe)
          : warning
          ? const Color(0xfffff4df)
          : const Color(0xffe8f7f1),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      text.tr(context),
      style: TextStyle(
        fontSize: 11,
        height: 1.5,
        color: blue
            ? accountBlue
            : warning
            ? const Color(0xff8c651f)
            : const Color(0xff127968),
      ),
    ),
  );
}

class AccountValue extends StatelessWidget {
  const AccountValue(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label.tr(context),
            style: const TextStyle(
              fontSize: 12,
              color: accountMuted,
              height: 1.7,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value.tr(context),
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.7,
            ),
          ),
        ),
      ],
    ),
  );
}

String accountDate(dynamic value, {bool time = false}) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'غير محدد';
  final day = '${date.day}/${date.month}/${date.year}';
  return time
      ? '$day · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
      : day;
}
