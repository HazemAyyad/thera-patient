import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class PasswordCubit extends Cubit<PasswordState> {
  PasswordCubit() : super(PasswordState().init());
  final current = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  @override
  Future<void> close() {
    for (final c in [current, password, confirmation]) {
      c.dispose();
    }
    return super.close();
  }
}
