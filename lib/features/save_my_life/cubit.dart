import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';

class SaveMyLifeCubit extends Cubit<SaveMyLifeState> {
  SaveMyLifeCubit() : super(SaveMyLifeState().init());
}
