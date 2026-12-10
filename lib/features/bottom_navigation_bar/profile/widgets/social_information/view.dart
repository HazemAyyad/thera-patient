import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/localization/patient_strings.dart';
import '../../../../../core/services/patient_session.dart';
import '../../../../../core/shared_widgets/thera_profile_form.dart';
import '../../../../patient_account/account_forms.dart';

class SocialInformationPage extends StatefulWidget {
  const SocialInformationPage({super.key});
  @override
  State<SocialInformationPage> createState() => _SocialInformationPageState();
}

class _SocialInformationPageState extends State<SocialInformationPage> {
  final formKey = GlobalKey<FormState>();
  final governorate = TextEditingController(), town = TextEditingController();
  late Map<String, dynamic> original;
  String marital = '';
  bool restored = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (restored) return;
    restored = true;
    original = Map<String, dynamic>.from(
      context.read<PatientSession>().patient['personal_information'] as Map? ??
          {},
    );
    governorate.text = original['governorate']?.toString() ?? '';
    town.text = original['town']?.toString() ?? '';
    marital = original['marital_status']?.toString() ?? '';
  }

  @override
  void dispose() {
    governorate.dispose();
    town.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<PatientSession>();
    final options = <String>{
      '',
      'أعزب',
      'متزوج',
      'أخرى',
      if (marital.isNotEmpty) marital,
    };
    return TheraProfileForm(
      title: 'المعلومات الاجتماعية',
      formKey: formKey,
      busy: session.state.busy,
      error: session.state.error,
      saveKey: const ValueKey('social_save'),
      onSave: () {
        if (formKey.currentState?.validate() != true) return;
        savePatientProfile(context, {
          'personal_information': {
            ...original,
            'governorate': governorate.text.trim(),
            'town': town.text.trim(),
            'marital_status': marital,
          },
        });
      },
      children: [
        for (final field in [
          ('المحافظة', governorate, 'social_governorate'),
          ('البلدة', town, 'social_town'),
        ])
          TheraFieldLabel(
            label: field.$1,
            child: TextFormField(
              key: ValueKey(field.$3),
              controller: field.$2,
              style: TheraProfileForm.inputStyle,
              validator: (value) => (value?.trim().length ?? 0) > 100
                  ? 'الحد الأقصى 100 حرف'.tr(context)
                  : null,
            ),
          ),
        TheraFieldLabel(
          label: 'الحالة الاجتماعية',
          child: DropdownButtonFormField<String>(
            key: const ValueKey('social_marital'),
            initialValue: marital,
            isExpanded: true,
            style: TheraProfileForm.inputStyle,
            items: options
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(
                      ({
                                '': 'غير محددة',
                                'أعزب': 'أعزب/عزباء',
                                'متزوج': 'متزوج/ة',
                              }[value] ??
                              value)
                          .tr(context),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => marital = value ?? ''),
          ),
        ),
      ],
    );
  }
}
