import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class SecondRegisterScreenCubit extends Cubit<SecondRegisterScreenState> {
  SecondRegisterScreenCubit() : super(SecondRegisterScreenStateInit());
  final phone = TextEditingController(),
      alternativePhone = TextEditingController(),
      address = TextEditingController(),
      town = TextEditingController();
  DateTime? birthDate;
  final formKey = GlobalKey<FormState>();
  @override
  Future<void> close() {
    for (final c in [phone, alternativePhone, address, town]) {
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
