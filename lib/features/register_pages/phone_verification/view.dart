import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/patient_strings.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/shared_widgets/thera_button.dart';
import '../../../core/shared_widgets/thera_logo.dart';
import '../../../core/shared_widgets/thera_progress.dart';
import '../../../core/shared_widgets/thera_scaffold.dart';
import '../../../core/shared_widgets/thera_states.dart';
import '../../../core/shared_widgets/thera_success.dart';
import '../../../core/shared_widgets/thera_text_field.dart';
import '../../../core/theming/app_tokens.dart';
import '../../../core/theming/colors.dart';
import '../complete_profile/view.dart';

class PhoneVerificationPage extends StatefulWidget {
  const PhoneVerificationPage({super.key, this.completeRegistration = true});
  final bool completeRegistration;

  @override
  State<PhoneVerificationPage> createState() => _PhoneVerificationPageState();
}

class _PhoneVerificationPageState extends State<PhoneVerificationPage> {
  final code = TextEditingController();
  bool busy = false;
  String? error;
  String? developmentCode;

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendCode() => run(() async {
    final response = await context.read<PatientSession>().api.request(
      'POST',
      'auth/phone/code',
    );
    if (mounted) {
      setState(
        () => developmentCode = response['data']['development_code'] as String?,
      );
    }
  });

  Future<void> verify() => run(() async {
    if (!RegExp(r'^\d{6}$').hasMatch(code.text.trim())) {
      throw Exception('أدخل رمز تحقق مكوّنًا من 6 أرقام'.tr(context));
    }
    final session = context.read<PatientSession>();
    await session.api.request('POST', 'auth/phone/verify', {
      'code': code.text.trim(),
    });
    await session.load();
    if (mounted) {
      TheraFeedback.success(
        context,
        message: 'تم توثيق رقم الهاتف'.tr(context),
      );
      if (!widget.completeRegistration) {
        Navigator.of(context).pop();
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const CompleteProfilePage()),
      );
    }
  });

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return TheraScaffold(
      appBar: AppBar(leading: const BackButton()),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          const Center(child: TheraLogo(width: 72, height: 78)),
          const SizedBox(height: AppSpacing.lg),
          const TheraStepProgress(completedSteps: 2),
          const SizedBox(height: AppSpacing.xxl),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.cobalt.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.phone_android_rounded,
              color: AppColors.cobalt,
              size: 34,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'وثّق رقم هاتفك'.tr(context),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'أدخل رمز التحقق الذي يصلك على رقمك.'.tr(context),
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            session.patient['phone']?.toString() ?? '',
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (error != null) ...[
            TheraMessage(message: error!),
            const SizedBox(height: AppSpacing.md),
          ],
          if (developmentCode != null) ...[
            TheraMessage(
              message: '${'رمز التطوير'.tr(context)}: $developmentCode',
              icon: Icons.developer_mode,
              color: AppColors.warning,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TheraTextField(
            key: const ValueKey('verification_code'),
            controller: code,
            label: 'رمز التحقق'.tr(context),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.oneTimeCode],
            onSubmitted: (_) {
              if (!busy) verify();
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'توثيق الهاتف يتيح لك متابعة الحجز.'.tr(context),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.xl),
          TheraButton(
            label: 'تأكيد الرقم'.tr(context),
            busy: busy,
            onPressed: verify,
          ),
          const SizedBox(height: AppSpacing.sm),
          TheraButton(
            label: 'إرسال رمز التحقق'.tr(context),
            secondary: true,
            busy: busy,
            onPressed: sendCode,
          ),
        ],
      ),
    );
  }
}
