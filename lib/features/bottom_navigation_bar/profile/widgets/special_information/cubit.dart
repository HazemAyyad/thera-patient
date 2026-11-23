import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class SpecialInformationCubit extends Cubit<SpecialInformationState> {
  SpecialInformationCubit() : super(SpecialInformationState().init());
  final name = TextEditingController(), email = TextEditingController();
  void restore(Map<String, dynamic> data) {
    name.text = data['patient']['name'] as String;
    email.text = data['user']['email'] as String;
  }

  @override
  Future<void> close() {
    name.dispose();
    email.dispose();
    return super.close();
  }
}
