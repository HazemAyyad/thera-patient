import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';
import '../localization/patient_strings.dart';
import 'patient_alerts.dart';
import 'patient_api.dart';

class PatientSessionState {
  const PatientSessionState({
    this.data,
    this.busy = false,
    this.error,
    this.locked = false,
  });
  final Map<String, dynamic>? data;
  final bool busy;
  final String? error;
  final bool locked;
}

class PatientSession extends Cubit<PatientSessionState> {
  PatientSession(this.api) : super(const PatientSessionState());
  final PatientApi api;
  final Map<String, dynamic> registration = {};
  Map<String, dynamic> get patient =>
      Map<String, dynamic>.from(state.data?['patient'] as Map? ?? {});
  void Function()? onExpired;
  void Function()? onAuthenticated;

  Future<bool> run(Future<void> Function() action) async {
    emit(
      PatientSessionState(data: state.data, busy: true, locked: state.locked),
    );
    try {
      await action();
      if (!isClosed) {
        emit(PatientSessionState(data: state.data, locked: state.locked));
      }
      return true;
    } catch (e) {
      if (!isClosed) {
        emit(
          PatientSessionState(
            data: state.data,
            error: e.toString().replaceFirst('Exception: ', ''),
            locked: state.locked,
          ),
        );
      }
      return false;
    }
  }

  Future<void> restore() => run(() async {
    api.onUnauthorized = () {
      if (isClosed) return;
      emit(const PatientSessionState());
      PatientAlerts.instance.detach();
      onExpired?.call();
    };
    await api.restore();
    if (api.token == null) return;
    if (await api.storage.read(key: 'thera_biometric') == 'true') {
      emit(const PatientSessionState(locked: true));
      return;
    }
    await load();
  }).then((_) {});

  Future<bool> unlockSavedSession() => run(() async {
    if (!state.locked || api.token == null) return;
    final english = PatientLanguage.locale.value.languageCode == 'en';
    bool unlocked;
    try {
      unlocked = await LocalAuthentication().authenticate(
        localizedReason: english
            ? 'Unlock your saved THERA session'
            : 'افتح حساب THERA المحفوظ',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      throw Exception(
        english
            ? 'Biometric authentication is unavailable. Try again or use your password.'
            : 'تعذّر استخدام البصمة. حاول مجددًا أو استخدم كلمة المرور.',
      );
    }
    if (!unlocked) {
      throw Exception(
        english
            ? 'Biometrics were not confirmed. Try again or use your password.'
            : 'لم يتم تأكيد البصمة. يمكنك المحاولة مجددًا أو استخدام كلمة المرور.',
      );
    }
    await load();
  });

  void usePassword() {
    api.token = null;
    emit(const PatientSessionState());
  }

  Future<void> load() async {
    final data =
        (await api.request('GET', 'auth/me'))['data'] as Map<String, dynamic>;
    if (isClosed) return;
    emit(PatientSessionState(data: data, busy: state.busy));
    onAuthenticated?.call();
    try {
      await PatientAlerts.instance.attach(api);
    } catch (_) {}
    try {
      await PatientAlerts.instance.syncReminders();
    } catch (_) {}
  }

  Future<bool> login(String email, String password) => run(() async {
    api.token = null;
    await api.authenticate('login', {
      'email': email.trim(),
      'password': password,
    });
    await load();
  });

  Future<bool> register() => run(() async {
    api.token = null;
    await api.authenticate('register', {
      'name': registration['name'],
      'email': registration['email'],
      'password': registration['password'],
      'password_confirmation': registration['password_confirmation'],
      'phone': registration['phone'],
      'terms_accepted': registration['terms_accepted'] == true,
    });
    await load();
    await api.request('PUT', 'patient/profile', {
      'birth_date': registration['birth_date'],
      'gender': registration['gender'] ?? 'unspecified',
      'address': registration['address'],
      'personal_information': registration['personal_information'] ?? {},
      'health_information': {'blood_group': registration['blood_group'] ?? ''},
    });
    await load();
    final enableBiometric = registration['enable_biometric'] == true;
    registration.clear();
    if (enableBiometric) {
      try {
        final authentication = LocalAuthentication();
        if (await authentication.isDeviceSupported() &&
            await authentication.authenticate(
              localizedReason: PatientLanguage.locale.value.languageCode == 'en'
                  ? 'Enable secure THERA unlock on this device'
                  : 'تأكيد تفعيل فتح THERA على هذا الجهاز',
              options: const AuthenticationOptions(stickyAuth: true),
            )) {
          await api.storage.write(key: 'thera_biometric', value: 'true');
        }
      } catch (_) {}
    }
  });

  Future<bool> logout() => run(() async {
    registration.clear();
    await PatientAlerts.instance.detach();
    try {
      await api.request('POST', 'auth/logout');
    } catch (_) {
      // Local sign-out must still complete while the server is unreachable.
    } finally {
      await api.clear();
      if (!isClosed) emit(const PatientSessionState());
      onExpired?.call();
    }
  });
}
