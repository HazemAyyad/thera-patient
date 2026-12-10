import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/patient_strings.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/shared_widgets/thera_button.dart';
import '../../../core/shared_widgets/thera_progress.dart';
import '../../../core/shared_widgets/thera_scaffold.dart';
import '../../../core/shared_widgets/thera_states.dart';
import '../../../core/shared_widgets/thera_success.dart';
import '../../../core/shared_widgets/thera_text_field.dart';
import '../../../core/theming/app_tokens.dart';
import '../../../core/theming/colors.dart';
import '../../patient_account/biometric_page.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final birthDate = TextEditingController();
  final address = TextEditingController();
  String? gender;

  Future<void> finish({bool save = true}) async {
    final session = context.read<PatientSession>();
    if (save) {
      final succeeded = await session.run(() async {
        await session.api.request('PUT', 'patient/profile', {
          'birth_date': birthDate.text.trim().isEmpty
              ? null
              : birthDate.text.trim(),
          'gender': gender,
          'address': address.text.trim().isEmpty ? null : address.text.trim(),
        });
        await session.load();
      });
      if (!succeeded || !mounted) return;
      TheraFeedback.success(context, message: 'تم حفظ البيانات'.tr(context));
    }
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              PatientBiometricPage(api: session.api, onboarding: true),
        ),
      );
    }
  }

  @override
  void dispose() {
    birthDate.dispose();
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PatientSession, PatientSessionState>(
      builder: (context, state) {
        return TheraScaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            actions: [
              TextButton(
                onPressed: state.busy ? null : () => finish(save: false),
                child: Text('إكمال لاحقًا'.tr(context)),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            children: [
              const TheraStepProgress(completedSteps: 3),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'كمّل بيانات ملفك'.tr(context),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'تستطيع تعديل هذه البيانات لاحقًا من حسابك.'.tr(context),
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (state.error != null) ...[
                TheraMessage(message: state.error!),
                const SizedBox(height: AppSpacing.md),
              ],
              TheraTextField(
                controller: birthDate,
                label: 'تاريخ الميلاد'.tr(context),
                hint: 'YYYY-MM-DD',
                keyboardType: TextInputType.datetime,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: gender,
                decoration: InputDecoration(labelText: 'الجنس'.tr(context)),
                items:
                    [
                          ('male', 'ذكر'),
                          ('female', 'أنثى'),
                          ('unspecified', 'غير محدد'),
                        ]
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.$1,
                            child: Text(item.$2.tr(context)),
                          ),
                        )
                        .toList(),
                onChanged: state.busy
                    ? null
                    : (value) => setState(() => gender = value),
              ),
              const SizedBox(height: AppSpacing.md),
              TheraTextField(
                controller: address,
                label: 'العنوان'.tr(context),
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: AppSpacing.xl),
              TheraButton(
                label: 'حفظ والمتابعة'.tr(context),
                busy: state.busy,
                onPressed: finish,
              ),
            ],
          ),
        );
      },
    );
  }
}
