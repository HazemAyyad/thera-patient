import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/patient_session.dart';
import '../patient_account/booking_flow.dart';

class DoctorDetailsPage extends StatelessWidget {
  const DoctorDetailsPage({super.key, this.services = const [], this.patient});
  final List<Map<String, dynamic>> services;
  final Map<String, dynamic>? patient;
  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return PatientBookingFlowPage(
      api: session.api,
      patient: patient ?? session.patient,
      initialServices: services,
    );
  }
}
