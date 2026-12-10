import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class HealthInformationCubit extends Cubit<HealthInformationState> {
  HealthInformationCubit() : super(HealthInformationStateInit());

  static const bloodGroups = [
    '',
    'O+',
    'A+',
    'B+',
    'AB+',
    'O-',
    'A-',
    'B-',
    'AB-',
  ];
  String bloodGroup = '';
  final allergies = TextEditingController(),
      medications = TextEditingController(),
      familyHistory = TextEditingController(),
      emergency = TextEditingController();
  void restore(Map data) {
    final storedGroup = (data['blood_group']?.toString() ?? '')
        .trim()
        .toUpperCase()
        .replaceAll('−', '-');
    bloodGroup = bloodGroups.contains(storedGroup) ? storedGroup : '';
    allergies.text = data['allergies'] as String? ?? '';
    medications.text = data['medications'] as String? ?? '';
    familyHistory.text = data['family_history'] as String? ?? '';
    emergency.text = data['emergency_contact'] as String? ?? '';
  }

  @override
  Future<void> close() {
    for (final c in [allergies, medications, familyHistory, emergency]) {
      c.dispose();
    }
    return super.close();
  }

  void onChangedBloodGroups(String? value) {
    bloodGroup = value ?? '';
    emit(OnChangeBloodGroups());
  }

  Map<String, dynamic> payload() => {
    'health_information': {
      'blood_group': bloodGroup,
      'allergies': allergies.text.trim(),
      'medications': medications.text.trim(),
      'family_history': familyHistory.text.trim(),
      'emergency_contact': emergency.text.trim(),
    },
  };
}
