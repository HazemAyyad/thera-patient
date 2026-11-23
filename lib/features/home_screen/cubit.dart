import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/patient_api.dart';

import 'state.dart';

class HomeScreenCubit extends Cubit<HomeScreenState> {
  HomeScreenCubit() : super(HomeScreenState().init());
  Map<String, dynamic>? appointment;
  String? error;
  bool busy = false;
  Future<void> load(PatientApi api, String patient) async {
    busy = true;
    emit(HomeScreenState());
    try {
      final rows =
          (await api.request('GET', 'patients/$patient/appointments'))['data']
              as List;
      final upcoming =
          rows
              .where(
                (r) =>
                    ['confirmed', 'pending_payment'].contains(r['status']) &&
                    DateTime.parse(
                      r['starts_at'] as String,
                    ).isAfter(DateTime.now()),
              )
              .toList()
            ..sort(
              (a, b) => DateTime.parse(
                a['starts_at'],
              ).compareTo(DateTime.parse(b['starts_at'])),
            );
      appointment = upcoming.isEmpty
          ? null
          : Map<String, dynamic>.from(upcoming.first as Map);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      busy = false;
      if (!isClosed) emit(HomeScreenState());
    }
  }
}
