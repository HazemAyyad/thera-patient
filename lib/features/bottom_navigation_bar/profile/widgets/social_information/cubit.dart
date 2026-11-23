import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class SocialInformationCubit extends Cubit<SocialInformationState> {
  SocialInformationCubit() : super(SocialInformationStateInit());
  final address = TextEditingController(),
      town = TextEditingController(),
      phone = TextEditingController(),
      alternativePhone = TextEditingController();
  DateTime? birthDate;
  void restore(Map<String, dynamic> data) {
    birthDate = DateTime.tryParse(data['birth_date'] as String? ?? '');
    address.text = data['address'] as String? ?? '';
    phone.text = data['phone'] as String? ?? '';
    selectedGender = data['gender'] == 'male'
        ? 'ذكر'
        : data['gender'] == 'female'
        ? 'أنثي'
        : null;
    final personal = data['personal_information'] as Map? ?? {};
    town.text = personal['town'] as String? ?? '';
    alternativePhone.text = personal['alternative_phone'] as String? ?? '';
    selectedGenderGovernorate = personal['governorate'] as String?;
    selectedGenderSocialState = personal['marital_status'] as String?;
  }

  @override
  Future<void> close() {
    for (final c in [address, town, phone, alternativePhone]) {
      c.dispose();
    }
    return super.close();
  }

  String? selectedGender;

  void onChanged(String? value) {
    selectedGender = value;
    emit(OnChange());
  }

  String? selectedGenderGovernorate;

  void onChangedGovernorate(String? value) {
    selectedGenderGovernorate = value;
    emit(OnChangeGovernorate());
  }

  String? selectedGenderSocialState;

  void onChangedSocialState(String? value) {
    selectedGenderSocialState = value;
    emit(OnChangeSocialState());
  }
}
