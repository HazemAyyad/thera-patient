import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_design_icon.dart';
import 'biometric_page.dart';
import 'password_flow.dart';
import 'engagement.dart';
import 'family.dart';
import 'bookings.dart';
import 'records.dart';

Future<T?> openAccountPage<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

class PatientSettingsPage extends StatelessWidget {
  const PatientSettingsPage({super.key, required this.api});
  final PatientApi api;
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'الإعدادات والأمان',
    children: [
      AccountLink(
        key: const ValueKey('settings_sessions'),
        title: 'الأجهزة والجلسات',
        icon: 'monitor-smartphone',
        onTap: () => openAccountPage(context, PatientSessionsPage(api: api)),
      ),
      AccountLink(
        key: const ValueKey('settings_password'),
        title: 'تغيير كلمة المرور',
        icon: 'key-round',
        onTap: () => openAccountPage(
          context,
          const PatientPasswordPage(flow: PasswordFlow.change),
        ),
      ),
      AccountLink(
        key: const ValueKey('settings_biometric'),
        title: 'الفتح بالبصمة',
        icon: 'fingerprint',
        onTap: () => openAccountPage(context, PatientBiometricPage(api: api)),
      ),
      AccountLink(
        key: const ValueKey('settings_notifications'),
        title: 'الإشعارات',
        icon: 'bell',
        onTap: () =>
            openAccountPage(context, PatientNotificationsPage(api: api)),
      ),
      TheraFieldLabel(
        label: 'لغة التطبيق',
        child: DropdownButtonFormField<String>(
          key: ValueKey(
            'settings_language_${Localizations.localeOf(context).languageCode}',
          ),
          initialValue: Localizations.localeOf(context).languageCode,
          style: TheraProfileForm.inputStyle,
          items: const [
            DropdownMenuItem(value: 'ar', child: Text('العربية')),
            DropdownMenuItem(value: 'en', child: Text('English')),
          ],
          onChanged: (value) async {
            if (value == null ||
                value == PatientLanguage.locale.value.languageCode) {
              return;
            }
            try {
              await PatientLanguage.select(value);
              if (context.mounted) {
                TheraFeedback.success(
                  context,
                  message: 'تم تغيير لغة التطبيق'.tr(context),
                );
              }
            } catch (_) {
              if (context.mounted) {
                TheraFeedback.error(
                  context,
                  message: 'تعذّر حفظ لغة التطبيق'.tr(context),
                );
              }
            }
          },
        ),
      ),
      AccountLink(
        key: const ValueKey('settings_privacy'),
        title: 'الشروط والخصوصية',
        icon: 'shield',
        onTap: () => openAccountPage(context, PatientPrivacyPage(api: api)),
      ),
      AccountLink(
        key: const ValueKey('settings_help'),
        title: 'المساعدة',
        icon: 'circle-help',
        onTap: () => openAccountPage(context, PatientHelpPage(api: api)),
      ),
    ],
  );
}

class PatientSessionsPage extends StatefulWidget {
  const PatientSessionsPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientSessionsPage> createState() => _PatientSessionsPageState();
}

class _PatientSessionsPageState extends State<PatientSessionsPage> {
  List<dynamic> sessions = [];
  bool busy = false;
  String? error;
  bool isCurrent(Map row) =>
      widget.api.token?.split('|').first == row['id'].toString();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request('GET', 'auth/sessions');
      if (mounted) setState(() => sessions = result['data'] as List);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> revoke(Map row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('إنهاء الجلسة'.tr(context)),
        content: Text('سيحتاج هذا الجهاز إلى تسجيل الدخول مجددًا.'.tr(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('إنهاء الجلسة'.tr(context)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.request('DELETE', 'auth/sessions/${row['id']}');
      final result = await widget.api.request('GET', 'auth/sessions');
      if (mounted) {
        setState(() => sessions = result['data'] as List);
        TheraFeedback.success(context, message: 'تم إنهاء الجلسة'.tr(context));
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'الأجهزة والجلسات',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      for (final row in sessions)
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (isCurrent(row as Map)) ...[
                    const TheraDesignIcon('monitor-smartphone', size: 28),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCurrent(row)
                              ? 'هذا الجهاز'.tr(context)
                              : '${row['name']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        if (isCurrent(row))
                          Text(
                            '${row['name']}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: accountMuted,
                              height: 1.8,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!isCurrent(row))
                AccountValue(
                  'آخر استخدام',
                  accountDate(row['last_used_at'], time: true),
                ),
              if (row['expires_at'] != null)
                AccountValue('انتهاء الجلسة', accountDate(row['expires_at'])),
              if (isCurrent(row))
                const AccountBadge('الجلسة الحالية')
              else
                AccountButton(
                  key: ValueKey('revoke_session_${row['id']}'),
                  label: 'إنهاء الجلسة',
                  secondary: true,
                  onPressed: busy ? null : () => revoke(row),
                ),
            ],
          ),
        ),
      if (!busy && error == null && sessions.isEmpty)
        const TheraEmptyState(
          title: 'لا توجد جلسات',
          description: 'ستظهر جلسات أجهزتك هنا.',
          icon: Icons.devices_rounded,
        ),
      const AccountNote(
        'إنهاء الجلسة يتطلب تسجيل الدخول على ذلك الجهاز مجددًا.',
      ),
    ],
  );
}

class PatientPrivacyPage extends StatelessWidget {
  const PatientPrivacyPage({super.key, required this.api});
  final PatientApi api;
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'الشروط والخصوصية',
    children: [
      AccountCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'شروط الاستخدام'.tr(context),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              'النص المعتمد ورقم نسخته وتاريخ سريانه غير متاحين حاليًا.'.tr(
                context,
              ),
              style: const TextStyle(
                color: accountMuted,
                height: 1.8,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      AccountCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'التعامل مع البيانات'.tr(context),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              'ستظهر تفاصيل الاستخدام والاحتفاظ وحقوقك عند نشر السياسة المعتمدة.'
                  .tr(context),
              style: const TextStyle(
                color: accountMuted,
                height: 1.8,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      AccountButton(
        label: 'إدارة موافقاتي',
        secondary: true,
        onPressed: () => openAccountPage(
          context,
          PatientRecordsPage(
            api: api,
            patient: context.read<PatientSession>().patient,
            consentsOnly: true,
          ),
        ),
      ),
    ],
  );
}

class PatientHelpPage extends StatelessWidget {
  const PatientHelpPage({super.key, required this.api});
  final PatientApi api;
  @override
  Widget build(BuildContext context) {
    final patient = context.read<PatientSession>().patient;
    return TheraAccountPage(
      title: 'المساعدة',
      children: [
        Text(
          'كيف نساعدك؟'.tr(context),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        AccountLink(
          title: 'متابعة موعد أو تغيير حجز',
          icon: 'calendar-days',
          onTap: () => openAccountPage(
            context,
            PatientBookingsPage(api: api, patient: patient, initialTab: 1),
          ),
        ),
        AccountLink(
          title: 'التحقق من نتيجة الدفع',
          icon: 'credit-card',
          onTap: () => openAccountPage(
            context,
            PatientBookingsPage(api: api, patient: patient, initialTab: 1),
          ),
        ),
        AccountLink(
          title: 'الوصول لملف فرد من الأسرة',
          icon: 'users-round',
          onTap: () => openAccountPage(context, PatientFamilyPage(api: api)),
        ),
        AccountLink(
          title: 'الحساب والأمان',
          icon: 'settings2',
          onTap: () => openAccountPage(context, PatientSettingsPage(api: api)),
        ),
        const AccountNote('تظهر بيانات التواصل مع الدعم بعد اعتماد القناة.'),
      ],
    );
  }
}
