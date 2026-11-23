import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class HealthInformationCubit extends Cubit<HealthInformationState> {
  HealthInformationCubit() : super(HealthInformationStateInit());

  String? selectedGenderBloodGroups;
  final allergies = TextEditingController(),
      medications = TextEditingController(),
      familyHistory = TextEditingController(),
      emergency = TextEditingController();
  void restore(Map data) {
    selectedGenderBloodGroups =
        (data['blood_group'] as String?)?.isEmpty == false
        ? data['blood_group'] as String
        : null;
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
    selectedGenderBloodGroups = value;
    emit(OnChangeBloodGroups());
  }
}
