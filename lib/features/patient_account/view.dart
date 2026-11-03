import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/patient_api.dart';
import 'bookings.dart';
import 'family.dart';
import 'engagement.dart';
import '../../core/services/patient_alerts.dart';
import 'settings.dart';
import 'package:local_auth/local_auth.dart';

class PatientAccountCubit extends Cubit<Map<String, dynamic>?> {
  PatientAccountCubit(this.api) : super(null);
  final PatientApi api;
  void signedOut() => emit(null);
  Future<void> load() async {
    final data =
        (await api.request('GET', 'auth/me'))['data'] as Map<String, dynamic>;
    if (!isClosed) {
      emit(data);
    }
  }
}

class PatientAccountPage extends StatefulWidget {
  const PatientAccountPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientAccountPage> createState() => _PatientAccountPageState();
}

class _PatientAccountPageState extends State<PatientAccountPage>
    with WidgetsBindingObserver {
  late final PatientAccountCubit cubit = PatientAccountCubit(widget.api);
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final code = TextEditingController();
  bool registering = false, busy = false, terms = false;
  String? error, developmentCode;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.api.onUnauthorized = () {
      if (!mounted) return;
      cubit.signedOut();
      Navigator.of(context).popUntil((route) => route.isFirst);
      PatientAlerts.instance.detach();
    };
    restore();
  }

  Future<void> restore() async {
    await run(() async {
      await widget.api.restore();
      if (widget.api.token != null &&
          await widget.api.storage.read(key: 'thera_biometric') == 'true') {
        if (!mounted) return;
        final unlocked = await LocalAuthentication().authenticate(
          localizedReason: 'افتح حساب THERA المحفوظ'.tr(context),
          options: const AuthenticationOptions(stickyAuth: true),
        );
        if (!unlocked) {
          widget.api.token = null;
          return;
        }
      }
      if (widget.api.token != null) {
        await cubit.load();
        await connectAlerts();
      }
    });
  }

  @override
  void dispose() {
    widget.api.onUnauthorized = null;
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [email, password, name, phone, code]) {
      c.dispose();
    }
    cubit.close();
    super.dispose();
  }

  Future<void> connectAlerts() async {
    PatientAlerts.instance.openNotification = (id) async {
      if (!mounted || widget.api.token == null) return;
      await run(() => openPatientNotification(context, widget.api, id));
    };
    try {
      await PatientAlerts.instance.attach(widget.api);
      await PatientAlerts.instance.syncReminders();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.api.token != null &&
        !busy) {
      run(() async {
        await cubit.load();
        await connectAlerts();
      });
    }
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (widget.api.token == null && !cubit.isClosed) {
        cubit.signedOut();
      }
      if (mounted) {
        setState(() {
          error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Widget field(
    TextEditingController controller,
    String label, {
    bool secret = false,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextField(
      controller: controller,
      obscureText: secret,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label.tr(context),
        filled: true,
        fillColor: const Color(0xffeaf7fc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
  Future<void> editProfile(Map<String, dynamic> patient) async {
    final profileName = TextEditingController(text: patient['name'] as String?);
    final address = TextEditingController(text: patient['address'] as String?);
    final health = Map<String, dynamic>.from(
      patient['health_information'] as Map? ?? {},
    );
    final allergy = TextEditingController(text: health['allergies'] as String?);
    final birth = TextEditingController(
      text: (patient['birth_date'] as String? ?? '').split('T').first,
    );
    final gender = TextEditingController(
      text: patient['gender'] as String? ?? 'unspecified',
    );
    final blood = TextEditingController(text: health['blood_group'] as String?);
    final medications = TextEditingController(
      text: health['medications'] as String?,
    );
    final familyHistory = TextEditingController(
      text: health['family_history'] as String?,
    );
    final emergency = TextEditingController(
      text: health['emergency_contact'] as String?,
    );
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const PatientText('المعلومات الشخصية والصحية'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(profileName, 'الاسم'),
              field(birth, 'تاريخ الميلاد YYYY-MM-DD'),
              DropdownButtonFormField<String>(
                initialValue: gender.text,
                decoration: InputDecoration(labelText: 'الجنس'.tr(context)),
                items: const [
                  DropdownMenuItem(
                    value: 'unspecified',
                    child: PatientText('غير محدد'),
                  ),
                  DropdownMenuItem(value: 'male', child: PatientText('ذكر')),
                  DropdownMenuItem(value: 'female', child: PatientText('أنثى')),
                ],
                onChanged: (value) => gender.text = value ?? 'unspecified',
              ),
              field(address, 'العنوان'),
              field(blood, 'فصيلة الدم التي أدخلتها بنفسك'),
              field(allergy, 'الحساسيات التي أدخلتها بنفسك'),
              field(medications, 'الأدوية الشخصية'),
              field(familyHistory, 'التاريخ العائلي'),
              field(emergency, 'جهة اتصال الطوارئ'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const PatientText('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const PatientText('حفظ'),
          ),
        ],
      ),
    );
    if (save == true) {
      await run(() async {
        await widget.api.request('PUT', 'patient/profile', {
          'name': profileName.text.trim(),
          'address': address.text.trim(),
          'birth_date': birth.text.trim().isEmpty ? null : birth.text.trim(),
          'gender': gender.text,
          'health_information': {
            ...health,
            'allergies': allergy.text.trim(),
            'blood_group': blood.text.trim(),
            'medications': medications.text.trim(),
            'family_history': familyHistory.text.trim(),
            'emergency_contact': emergency.text.trim(),
          },
        });
        await cubit.load();
      });
    }
    profileName.dispose();
    address.dispose();
    allergy.dispose();
    for (final controller in [
      birth,
      gender,
      blood,
      medications,
      familyHistory,
      emergency,
    ]) {
      controller.dispose();
    }
  }

  Future<void> recover() async {
    final resetCode = TextEditingController();
    final newPassword = TextEditingController();
    await run(() async {
      final response = await widget.api.request(
        'POST',
        'auth/forgot-password',
        {'email': email.text.trim()},
      );
      if (!mounted) return;
      final data = response['data'] as Map;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const PatientText('استعادة الدخول'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PatientText(data['message'] as String),
              if (data['development_code'] != null)
                SelectableText('رمز التطوير: ${data['development_code']}'),
              field(resetCode, 'رمز التحقق'),
              field(newPassword, 'كلمة المرور الجديدة', secret: true),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const PatientText('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const PatientText('تغيير'),
            ),
          ],
        ),
      );
      if (ok == true) {
        await widget.api.request('POST', 'auth/reset-password', {
          'email': email.text.trim(),
          'code': resetCode.text.trim(),
          'password': newPassword.text,
          'password_confirmation': newPassword.text,
        });
      }
    });
    resetCode.dispose();
    newPassword.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PatientAccountCubit, Map<String, dynamic>?>(
    bloc: cubit,
    builder: (context, data) => Scaffold(
      appBar: AppBar(
        title: const PatientText('THERA'),
        actions: [
          TextButton(
            onPressed: () async {
              await PatientLanguage.toggle();
              if (widget.api.token != null) await connectAlerts();
            },
            child: Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? 'English'
                  : 'العربية',
            ),
          ),
          if (data != null)
            IconButton(
              tooltip: 'تحديث'.tr(context),
              onPressed: busy ? null : () => run(cubit.load),
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  height: 130,
                  decoration: BoxDecoration(
                    color: const Color(0xff101c35),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Image.asset(
                    'assets/images/thera-logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                if (busy) const LinearProgressIndicator(),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: PatientText(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (data == null) ...[
                  PatientText(
                    registering ? 'إنشاء حساب المريض' : 'تسجيل الدخول',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (registering) ...[
                    field(name, 'الاسم'),
                    field(
                      phone,
                      'الهاتف بصيغته الدولية +970...',
                      keyboard: TextInputType.phone,
                    ),
                  ],
                  field(
                    email,
                    'البريد الإلكتروني',
                    keyboard: TextInputType.emailAddress,
                  ),
                  field(password, 'كلمة المرور', secret: true),
                  if (registering)
                    CheckboxListTile(
                      value: terms,
                      onChanged: busy
                          ? null
                          : (value) => setState(() => terms = value ?? false),
                      title: const PatientText(
                        'أوافق على إنشاء الحساب ومعالجة بياناتي لتقديم الخدمة الطبية',
                      ),
                    ),
                  FilledButton(
                    onPressed: busy || (registering && !terms)
                        ? null
                        : () => run(() async {
                            await widget.api.authenticate(
                              registering ? 'register' : 'login',
                              {
                                'email': email.text.trim(),
                                'password': password.text,
                                if (registering) ...{
                                  'name': name.text.trim(),
                                  'phone': phone.text.trim(),
                                  'password_confirmation': password.text,
                                  'terms_accepted': terms,
                                },
                              },
                            );
                            password.clear();
                            await cubit.load();
                            await connectAlerts();
                          }),
                    child: PatientText(registering ? 'إنشاء الحساب' : 'دخول'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => registering = !registering),
                    child: PatientText(
                      registering ? 'لدي حساب' : 'إنشاء حساب جديد',
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : recover,
                    child: const PatientText('نسيت كلمة المرور'),
                  ),
                ] else ...[
                  PatientText(
                    'مرحبًا ${data['patient']['name']}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  SelectableText(
                    'رقم ملف THERA: TH-${data['patient']['public_id']}'.tr(
                      context,
                    ),
                  ),
                  PatientText(
                    '${data['user']['email']}\n${data['patient']['phone']}',
                  ),
                  if (data['patient']['phone_verified_at'] == null) ...[
                    const PatientText('وثّق الهاتف لتفعيل الحجز'),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => run(() async {
                              final r = await widget.api.request(
                                'POST',
                                'auth/phone/code',
                              );
                              setState(
                                () => developmentCode =
                                    r['data']['development_code'] as String?,
                              );
                            }),
                      child: const PatientText('طلب رمز التحقق'),
                    ),
                    if (developmentCode != null)
                      SelectableText(
                        'رمز التطوير: $developmentCode'.tr(context),
                      ),
                    field(code, 'رمز التحقق', keyboard: TextInputType.number),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => run(() async {
                              await widget.api.request(
                                'POST',
                                'auth/phone/verify',
                                {'code': code.text.trim()},
                              );
                              code.clear();
                              developmentCode = null;
                              await cubit.load();
                            }),
                      child: const PatientText('توثيق الهاتف'),
                    ),
                  ] else
                    const ListTile(
                      leading: Icon(Icons.verified, color: Colors.teal),
                      title: PatientText('الهاتف موثّق'),
                    ),
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const PatientText('المعلومات الشخصية والصحية'),
                    onTap: busy
                        ? null
                        : () => editProfile(
                            Map<String, dynamic>.from(data['patient'] as Map),
                          ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.security),
                    title: const PatientText('أمان الحساب'),
                    onTap: busy
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  PatientSettingsPage(api: widget.api),
                            ),
                          ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.family_restroom),
                    title: const PatientText('ملفي والأسرة والسجل الصحي'),
                    onTap: busy
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  PatientFamilyPage(api: widget.api),
                            ),
                          ),
                  ),
                  if (data['patient']['booking_enabled'] == true)
                    ListTile(
                      leading: const Icon(Icons.calendar_month),
                      title: const PatientText('الأطباء والحجز ومواعيدي'),
                      onTap: busy
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => PatientBookingsPage(
                                  api: widget.api,
                                  patient: Map<String, dynamic>.from(
                                    data['patient'] as Map,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ListTile(
                    leading: const Icon(Icons.notifications_none),
                    title: const PatientText('الإشعارات'),
                    onTap: busy
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  PatientNotificationsPage(api: widget.api),
                            ),
                          ),
                  ),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => run(() async {
                            await PatientAlerts.instance.detach();
                            await widget.api.request('POST', 'auth/logout');
                            await widget.api.clear();
                            cubit.signedOut();
                          }),
                    child: const PatientText('تسجيل الخروج'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
