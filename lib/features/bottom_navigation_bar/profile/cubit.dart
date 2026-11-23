import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit() : super(ProfileState().init());
}
