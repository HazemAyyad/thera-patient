import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';

class PharmacyDetailsCubit extends Cubit<PharmacyDetailsState> {
  PharmacyDetailsCubit() : super(PharmacyDetailsStateInit());
  bool isFavorite = false;
  void addFavorite() {
    isFavorite = !isFavorite;
    emit(AddFavorite());
  }
}
