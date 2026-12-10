import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/localization/patient_strings.dart';
import '../../../../../core/services/patient_session.dart';
import '../../../../../core/shared_widgets/thera_design_icon.dart';
import '../../../../../core/shared_widgets/thera_profile_form.dart';
import '../../../../patient_account/account_forms.dart';
import 'cubit.dart';

class SpecialInformationPage extends StatelessWidget {
  const SpecialInformationPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        SpecialInformationCubit()
          ..restore(context.read<PatientSession>().state.data ?? {}),
    child: const _PersonalInformationForm(),
  );
}

class _PersonalInformationForm extends StatefulWidget {
  const _PersonalInformationForm();
  @override
  State<_PersonalInformationForm> createState() =>
      _PersonalInformationFormState();
}

class _PersonalInformationFormState extends State<_PersonalInformationForm> {
  final formKey = GlobalKey<FormState>();

  String? validateDate(String? input) {
    final value = input?.trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (!RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(value) ||
        parsed == null ||
        parsed.year < 1 ||
        SpecialInformationCubit.formatDate(parsed) != value) {
      return 'أدخل تاريخًا صالحًا بصيغة YYYY-MM-DD'.tr(context);
    }
    if (parsed.isAfter(DateUtils.dateOnly(DateTime.now()))) {
      return 'تاريخ الميلاد لا يمكن أن يكون في المستقبل'.tr(context);
    }
    return null;
  }

  Future<void> chooseBirthDate() async {
    final form = context.read<SpecialInformationCubit>();
    final today = DateUtils.dateOnly(DateTime.now());
    final parsed = DateTime.tryParse(form.birthDate.text.trim());
    final selected = await showDatePicker(
      context: context,
      initialDate: parsed != null && parsed.year >= 1 && !parsed.isAfter(today)
          ? parsed
          : today,
      firstDate: DateTime(1),
      lastDate: today,
      helpText: 'تاريخ الميلاد'.tr(context),
    );
    if (selected != null && mounted) {
      form.birthDate.text = SpecialInformationCubit.formatDate(selected);
    }
  }

  Future<void> save() async {
    if (context.read<PatientSession>().state.busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;
    await savePatientProfile(
      context,
      context.read<SpecialInformationCubit>().payload(
        context.read<PatientSession>().patient,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PatientSession, PatientSessionState>(
        builder: (context, state) {
          final form = context.read<SpecialInformationCubit>();
          return TheraProfileForm(
            title: 'المعلومات الشخصية',
            formKey: formKey,
            busy: state.busy,
            error: state.error,
            onSave: save,
            saveKey: const ValueKey('personal_save'),
            children: [
              TheraFieldLabel(
                label: 'الاسم',
                child: TextFormField(
                  key: const ValueKey('personal_name'),
                  controller: form.name,
                  style: TheraProfileForm.inputStyle,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'أدخل الاسم'.tr(context)
                      : value.trim().characters.length > 150
                      ? 'الاسم يجب ألا يتجاوز 150 حرفًا'.tr(context)
                      : null,
                ),
              ),
              TheraFieldLabel(
                label: 'تاريخ الميلاد',
                child: TextFormField(
                  key: const ValueKey('personal_birth_date'),
                  controller: form.birthDate,
                  style: TheraProfileForm.inputStyle,
                  keyboardType: TextInputType.datetime,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  validator: validateDate,
                  decoration: InputDecoration(
                    hintText: 'YYYY-MM-DD',
                    suffixIcon: IconButton(
                      key: const ValueKey('personal_date_picker'),
                      tooltip: 'اختيار تاريخ الميلاد'.tr(context),
                      onPressed: state.busy ? null : chooseBirthDate,
                      icon: const TheraDesignIcon(
                        'calendar-days',
                        size: 18,
                        color: Color(0xff515f80),
                      ),
                    ),
                  ),
                ),
              ),
              TheraFieldLabel(
                label: 'الجنس',
                child: DropdownButtonFormField<String>(
                  key: const ValueKey('personal_gender'),
                  initialValue: form.gender,
                  style: TheraProfileForm.inputStyle,
                  items:
                      [
                            ('male', 'ذكر'),
                            ('female', 'أنثى'),
                            ('unspecified', 'غير محدد'),
                          ]
                          .map(
                            (gender) => DropdownMenuItem(
                              value: gender.$1,
                              child: Text(gender.$2.tr(context)),
                            ),
                          )
                          .toList(),
                  onChanged: state.busy
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => form.gender = value);
                          }
                        },
                ),
              ),
              TheraFieldLabel(
                label: 'العنوان',
                child: TextFormField(
                  key: const ValueKey('personal_address'),
                  controller: form.address,
                  style: TheraProfileForm.inputStyle,
                  autofillHints: const [AutofillHints.fullStreetAddress],
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      (value?.trim().characters.length ?? 0) > 500
                      ? 'العنوان يجب ألا يتجاوز 500 حرف'.tr(context)
                      : null,
                ),
              ),
              TheraFieldLabel(
                label: 'هاتف بديل · اختياري',
                child: TextFormField(
                  key: const ValueKey('personal_alternative_phone'),
                  controller: form.alternativePhone,
                  style: TheraProfileForm.inputStyle,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(value.trim())
                      ? null
                      : 'أدخل رقم الهاتف مع رمز الدولة، مثل +970599123456'.tr(
                          context,
                        ),
                  onFieldSubmitted: (_) => save(),
                ),
              ),
            ],
          );
        },
      );
}
