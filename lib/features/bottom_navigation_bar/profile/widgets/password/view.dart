import '../../../../patient_account/password_flow.dart';

class PasswordPage extends PatientPasswordPage {
  const PasswordPage({super.key}) : super(flow: PasswordFlow.change);
}
