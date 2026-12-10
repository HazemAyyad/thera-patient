import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../../../core/services/patient_api.dart';

import 'state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchStateInit());
  String? selectedGender;
  int? specialtyId;
  final search = TextEditingController();
  List<dynamic> services = [];
  Set<Object?>? favoriteIds;
  bool busy = false;
  String? error;
  PatientApi? api;
  Future<void> load(PatientApi client) async {
    api = client;
    busy = true;
    error = null;
    emit(OnChange());
    try {
      final results = await client.request(
        'GET',
        'doctors?${Uri(queryParameters: {'q': search.text.trim(), 'include_facilities': '1', if (selectedGender != null) 'city': selectedGender!, if (specialtyId != null) 'specialty_id': '$specialtyId'}).query}',
      );
      services = results['data'] as List;
      try {
        final favorites = await client.request('GET', 'favorites');
        favoriteIds = (favorites['data'] as List)
            .map((row) => row['doctor_id'])
            .toSet();
      } catch (_) {
        favoriteIds = null;
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      busy = false;
      if (!isClosed) emit(OnChange());
    }
  }

  @override
  Future<void> close() {
    search.dispose();
    return super.close();
  }

  void onChanged(String? value) {
    selectedGender = value;
    if (api != null) load(api!);
  }
}
