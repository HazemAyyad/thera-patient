import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/patient_session.dart';
import '../patient_account/engagement.dart';

class MedicinePage extends StatelessWidget {
  const MedicinePage({super.key});
  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return PatientRemindersPage(api: session.api, patient: session.patient);
  }
}
