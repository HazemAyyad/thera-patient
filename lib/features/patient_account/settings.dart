import '../../core/shared_widgets/patient_panel.dart';
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/services/patient_api.dart';

class PatientSettingsPage extends StatefulWidget {
  const PatientSettingsPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientSettingsPage> createState() => _PatientSettingsPageState();
}

class _PatientSettingsPageState extends State<PatientSettingsPage> {
  List<dynamic> sessions = [];
  String? error;
  bool busy = false, biometric = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> load() => run(() async {
    final r = await widget.api.request('GET', 'auth/sessions');
    final enabled =
        await widget.api.storage.read(key: 'thera_biometric') == 'true';
    if (mounted) {
      setState(() {
        sessions = r['data'] as List;
        biometric = enabled;
      });
    }
  });
  Future<void> changePassword() async {
    final current = TextEditingController(),
        next = TextEditingController(),
        confirm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const PatientText('تغيير كلمة المرور'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: current,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'كلمة المرور الحالية'.tr(context),
                ),
              ),
              TextField(
                controller: next,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'كلمة المرور الجديدة'.tr(context),
                ),
              ),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'تأكيد كلمة المرور الجديدة'.tr(context),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const PatientText('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const PatientText('تغيير'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await run(() async {
        await widget.api.request('PUT', 'auth/password', {
          'current_password': current.text,
          'password': next.text,
          'password_confirmation': confirm.text,
        });
        final response = await widget.api.request('GET', 'auth/sessions');
        if (mounted) {
          setState(() => sessions = response['data'] as List);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: PatientText(
                'تم تغيير كلمة المرور وإغلاق الجلسات الأخرى.',
              ),
            ),
          );
        }
      });
    }
  }

  Future<void> setBiometric(bool enabled) => run(() async {
    if (enabled) {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) {
        throw Exception('الجهاز لا يدعم فتح الحساب الآمن.');
      }
      if (!mounted) return;
      if (!await auth.authenticate(
        localizedReason: 'تأكيد تفعيل فتح THERA على هذا الجهاز'.tr(context),
        options: const AuthenticationOptions(stickyAuth: true),
      )) {
        return;
      }
    }
    await widget.api.storage.write(
      key: 'thera_biometric',
      value: enabled.toString(),
    );
    if (mounted) {
      setState(() => biometric = enabled);
    }
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const PatientText('أمان الحساب')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          PatientText(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        SwitchListTile(
          value: biometric,
          onChanged: busy ? null : setBiometric,
          title: const PatientText('فتح الجلسة المحفوظة بأمان الجهاز'),
          subtitle: const PatientText(
            'بصمة أو قفل الجهاز؛ لا يثبت هوية فرد آخر.',
          ),
        ),
        OutlinedButton(
          onPressed: busy ? null : changePassword,
          child: const PatientText('تغيير كلمة المرور'),
        ),
        const PatientText(
          'جلسات الأجهزة',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        for (final session in sessions)
          PatientPanel(
            child: ListTile(
              title: PatientText('${session['name']}'),
              subtitle: PatientText(
                'انتهاء الجلسة: ${session['expires_at'] ?? 'غير محدد'}',
              ),
              trailing: TextButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        await widget.api.request(
                          'DELETE',
                          'auth/sessions/${session['id']}',
                        );
                        final r = await widget.api.request(
                          'GET',
                          'auth/sessions',
                        );
                        if (mounted) {
                          setState(() => sessions = r['data'] as List);
                        }
                      }),
                child: const PatientText('إنهاء الجلسة'),
              ),
            ),
          ),
      ],
    ),
  );
}
