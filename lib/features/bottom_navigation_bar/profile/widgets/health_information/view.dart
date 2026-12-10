import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/localization/patient_strings.dart';
import '../../../../../core/services/patient_session.dart';
import '../../../../../core/shared_widgets/thera_design_icon.dart';
import '../../../../../core/shared_widgets/thera_profile_form.dart';
import '../../../../patient_account/account_forms.dart';
import 'cubit.dart';
import 'state.dart';

class HealthInformationPage extends StatelessWidget {
  const HealthInformationPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => HealthInformationCubit()
      ..restore(
        context.read<PatientSession>().patient['health_information'] as Map? ??
            {},
      ),
    child: const _HealthInformationForm(),
  );
}

class _HealthInformationForm extends StatefulWidget {
  const _HealthInformationForm();
  @override
  State<_HealthInformationForm> createState() => _HealthInformationFormState();
}

class _HealthInformationFormState extends State<_HealthInformationForm> {
  final formKey = GlobalKey<FormState>();

  Future<void> save() async {
    if (context.read<PatientSession>().state.busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;
    await savePatientProfile(
      context,
      context.read<HealthInformationCubit>().payload(),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PatientSession, PatientSessionState>(
    builder: (context, session) =>
        BlocBuilder<HealthInformationCubit, HealthInformationState>(
          builder: (context, state) {
            final form = context.read<HealthInformationCubit>();
            return TheraProfileForm(
              title: 'المعلومات الصحية',
              formKey: formKey,
              onSave: save,
              busy: session.busy,
              error: session.error,
              saveLabel: 'حفظ المعلومات',
              saveKey: const ValueKey('health_save'),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xffeaf0fe),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const TheraDesignIcon('info', size: 17),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'هذه بيانات تدخلها أنت، وليست تشخيصًا طبيًا معتمدًا.'
                                .tr(context),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.9,
                              color: Color(0xff2354bd),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TheraFieldLabel(
                  label: 'فصيلة الدم',
                  child: DropdownButtonFormField<String>(
                    key: const ValueKey('health_blood_group'),
                    initialValue: form.bloodGroup,
                    style: TheraProfileForm.inputStyle,
                    items: HealthInformationCubit.bloodGroups
                        .map(
                          (group) => DropdownMenuItem(
                            value: group,
                            child: Text(
                              group.isEmpty
                                  ? 'غير معروفة'.tr(context)
                                  : group.replaceAll('-', '−'),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: session.busy ? null : form.onChangedBloodGroups,
                  ),
                ),
                for (final field in [
                  ('allergies', 'الحساسيات', form.allergies),
                  ('medications', 'الأدوية الشخصية', form.medications),
                  ('family_history', 'التاريخ العائلي', form.familyHistory),
                  ('emergency_contact', 'جهة اتصال الطوارئ', form.emergency),
                ])
                  TheraFieldLabel(
                    label: field.$2,
                    child: TextFormField(
                      key: ValueKey('health_${field.$1}'),
                      controller: field.$3,
                      style: TheraProfileForm.inputStyle,
                      minLines: field.$1 == 'emergency_contact' ? 1 : 3,
                      maxLines: field.$1 == 'emergency_contact' ? 1 : 6,
                      keyboardType: field.$1 == 'emergency_contact'
                          ? TextInputType.text
                          : TextInputType.multiline,
                      textInputAction: field.$1 == 'emergency_contact'
                          ? TextInputAction.done
                          : TextInputAction.newline,
                      validator: (value) =>
                          (value?.trim().characters.length ?? 0) > 2000
                          ? 'هذا الحقل يجب ألا يتجاوز 2000 حرف'.tr(context)
                          : null,
                      onFieldSubmitted: field.$1 == 'emergency_contact'
                          ? (_) => save()
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
  );
}
