import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class FirstRegisterCubit extends Cubit<FirstRegisterState> {
  FirstRegisterCubit() : super(FirstRegisterState().init());
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  bool termsAccepted = false;

  void restore(Map<String, dynamic> data) {
    name.text = data['name'] as String? ?? '';
    email.text = data['email'] as String? ?? '';
    phone.text = data['phone'] as String? ?? '';
    termsAccepted = data['terms_accepted'] as bool? ?? false;
  }

  void setTermsAccepted(bool value) {
    termsAccepted = value;
    emit(state.clone());
  }

  @override
  Future<void> close() {
    for (final c in [name, email, phone, password, confirmation]) {
      c.dispose();
    }
    return super.close();
  }
}
