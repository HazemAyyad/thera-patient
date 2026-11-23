import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class FirstRegisterCubit extends Cubit<FirstRegisterState> {
  FirstRegisterCubit() : super(FirstRegisterState().init());
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  void restore(Map<String, dynamic> data) {
    name.text = data['name'] as String? ?? '';
    email.text = data['email'] as String? ?? '';
  }

  @override
  Future<void> close() {
    for (final c in [name, email, password, confirmation]) {
      c.dispose();
    }
    return super.close();
  }
}
