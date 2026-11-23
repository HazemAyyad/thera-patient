import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';

class ThirdRegsterScreenCubit extends Cubit<ThirdRegsterScreenState> {
  ThirdRegsterScreenCubit() : super(ThirdRegsterScreenStateInit());
  String? selectedGenderBloodGroups;
  bool terms = false;
  void setTerms(bool value) {
    terms = value;
    emit(OnChangeBloodGroups());
  }

  void onChangedBloodGroups(String? value) {
    selectedGenderBloodGroups = value;
    emit(OnChangeBloodGroups());
  }
}
