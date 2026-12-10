import 'package:flutter/material.dart';

import '../localization/patient_strings.dart';
import 'thera_design_icon.dart';
import 'thera_states.dart';

class TheraProfileForm extends StatelessWidget {
  const TheraProfileForm({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
    this.busy = false,
    this.error,
    this.saveLabel = 'حفظ البيانات',
    this.saveKey,
    this.footer,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool busy;
  final String? error;
  final String saveLabel;
  final Key? saveKey;
  final Widget? footer;

  static const inputStyle = TextStyle(
    fontFamily: 'Almarai',
    fontSize: 14,
    height: 1.6,
    color: Color(0xff102047),
  );

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xffe0e5f4)),
    );
    final theme = Theme.of(context).copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xff2354bd), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xffbd3345)),
        ),
        errorMaxLines: 2,
      ),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: const Color(0xfff5f7ff),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Theme(
                data: theme,
                child: Form(
                  key: formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Row(
                        children: [
                          SizedBox.square(
                            dimension: 44,
                            child: IconButton.outlined(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).backButtonTooltip,
                              onPressed: busy
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: TheraDesignIcon(
                                Directionality.of(context) == TextDirection.rtl
                                    ? 'arrow-right'
                                    : 'arrow-left',
                                size: 19,
                                color: const Color(0xff102047),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                  color: Color(0xffe0e5f4),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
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
                                color: Color(0xff102047),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 19),
                      if (error != null) ...[
                        TheraMessage(message: error!),
                        const SizedBox(height: 12),
                      ],
                      AbsorbPointer(
                        absorbing: busy,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var index = 0;
                                index < children.length;
                                index++
                              ) ...[
                                children[index],
                                const SizedBox(height: 12),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: busy ? 0.55 : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            gradient: const LinearGradient(
                              colors: [Color(0xff2451d7), Color(0xff5b39bf)],
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x25263fac),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: SizedBox(
                            height: 49,
                            child: FilledButton(
                              key: saveKey,
                              onPressed: busy ? null : onSave,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                textStyle: const TextStyle(
                                  fontFamily: 'Almarai',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: busy
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(saveLabel.tr(context)),
                            ),
                          ),
                        ),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 17),
                        footer!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TheraFieldLabel extends StatelessWidget {
  const TheraFieldLabel({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label.tr(context),
        style: const TextStyle(
          fontSize: 12,
          height: 1.7,
          color: Color(0xff515f80),
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}
