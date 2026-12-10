import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class SpecialInformationCubit extends Cubit<SpecialInformationState> {
  SpecialInformationCubit() : super(SpecialInformationState().init());
  final name = TextEditingController();
  final birthDate = TextEditingController();
  final address = TextEditingController();
  final alternativePhone = TextEditingController();
  String gender = 'unspecified';

  void restore(Map<String, dynamic> data) {
    final patient = Map<String, dynamic>.from(data['patient'] as Map? ?? {});
    name.text = patient['name']?.toString() ?? '';
    final date = DateTime.tryParse(patient['birth_date']?.toString() ?? '');
    birthDate.text = date == null ? '' : formatDate(date);
    address.text = patient['address']?.toString() ?? '';
    alternativePhone.text =
        (patient['personal_information'] as Map?)?['alternative_phone']
            ?.toString() ??
        '';
    gender = ['male', 'female', 'unspecified'].contains(patient['gender'])
        ? patient['gender'] as String
        : 'unspecified';
  }

  static String formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> payload(Map<String, dynamic> patient) {
    final personal = Map<String, dynamic>.from(
      patient['personal_information'] as Map? ?? {},
    );
    return {
      'name': name.text.trim(),
      'birth_date': birthDate.text.trim().isEmpty
          ? null
          : birthDate.text.trim(),
      'gender': gender,
      'address': address.text.trim().isEmpty ? null : address.text.trim(),
      'personal_information': {
        for (final key in ['governorate', 'town', 'marital_status'])
          if (personal.containsKey(key)) key: personal[key],
        'alternative_phone': alternativePhone.text.trim().isEmpty
            ? null
            : alternativePhone.text.trim(),
      },
    };
  }

  @override
  Future<void> close() {
    for (final controller in [name, birthDate, address, alternativePhone]) {
      controller.dispose();
    }
    return super.close();
  }
}
