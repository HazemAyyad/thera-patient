import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import 'state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit() : super(LoginState().init());
  final email = TextEditingController();
  final password = TextEditingController();
  @override
  Future<void> close() {
    email.dispose();
    password.dispose();
    return super.close();
  }
}
