import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/patient_api.dart';

import 'state.dart';

class HomeScreenCubit extends Cubit<HomeScreenState> {
  HomeScreenCubit() : super(HomeScreenState().init());
  Map<String, dynamic>? appointment;
  String? error;
  bool busy = false;
  int _loadVersion = 0;
  Future<void> load(PatientApi api, String patient) async {
    final version = ++_loadVersion;
    busy = true;
    error = null;
    appointment = null;
    emit(HomeScreenState());
    try {
      final rows = <dynamic>[];
      var page = 1;
      var lastPage = 1;
      do {
        final response = await api.request(
          'GET',
          'patients/$patient/appointments${page == 1 ? '' : '?page=$page'}',
        );
        if (isClosed || version != _loadVersion) return;
        rows.addAll(response['data'] as List);
        lastPage = (response['meta']?['last_page'] as num?)?.toInt() ?? 1;
        page++;
      } while (page <= lastPage);
      final now = DateTime.now();
      final upcoming =
          rows
              .where(
                (r) =>
                    ['confirmed', 'pending_payment'].contains(r['status']) &&
                    (DateTime.tryParse(
                          r['starts_at']?.toString() ?? '',
                        )?.isAfter(now) ??
                        false),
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
      if (version == _loadVersion) {
        error = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (!isClosed && version == _loadVersion) {
        busy = false;
        emit(HomeScreenState());
      }
    }
  }
}
