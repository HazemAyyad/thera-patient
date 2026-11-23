import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../../../core/services/patient_api.dart';

import 'state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchStateInit());
  String? selectedGender;
  final search = TextEditingController();
  List<dynamic> services = [];
  List<String> cities = [];
  bool busy = false;
  String? error;
  PatientApi? api;
  Future<void> load(PatientApi client) async {
    api = client;
    busy = true;
    emit(OnChange());
    try {
      final results = await Future.wait([
        client.request(
          'GET',
          'doctors?q=${Uri.encodeQueryComponent(search.text.trim())}${selectedGender == null ? '' : '&city=${Uri.encodeQueryComponent(selectedGender!)}'}',
        ),
        client.request('GET', 'doctor-filters'),
      ]);
      services = results[0]['data'] as List;
      cities = (results[1]['data']['cities'] as List)
          .map((value) => value.toString())
          .toList();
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
    emit(OnChange());
    if (api != null) load(api!);
  }
}
