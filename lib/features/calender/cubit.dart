import 'package:flutter_bloc/flutter_bloc.dart';
import 'state.dart';

class CalenderCubit extends Cubit<CalenderState> {
  CalenderCubit() : super(CalenderState.initial());
  void availability(DateTime day, bool available) {
    emit(
      state.copyWith(
        availableDays: available
            ? [...state.availableDays, day]
            : state.availableDays,
        unavailableDays: available
            ? state.unavailableDays
            : [...state.unavailableDays, day],
      ),
    );
  }

  void selectDate(DateTime date) {
    emit(state.copyWith(selectedDate: date, focusedDate: date));
  }

  void changeMonth(DateTime newFocused) {
    emit(state.copyWith(focusedDate: newFocused));
  }
}
