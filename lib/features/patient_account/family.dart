import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import 'bookings.dart';
import 'records.dart';
import 'engagement.dart';

String delegationStatus(Map grant) {
  final expiry = DateTime.tryParse(grant['expires_at']?.toString() ?? '');
  if (grant['status'] == 'approved' &&
      expiry != null &&
      !expiry.isAfter(DateTime.now())) {
    return 'منتهي الصلاحية';
  }
  return {
        'pending': 'بانتظار المراجعة',
        'approved': 'معتمد',
        'rejected': 'مرفوض',
        'revoked': 'مسحوب',
      }[grant['status']] ??
      'غير محدد';
}

class PatientFamilyPage extends StatefulWidget {
  const PatientFamilyPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientFamilyPage> createState() => _PatientFamilyPageState();
}

class _PatientFamilyPageState extends State<PatientFamilyPage> {
  List<dynamic> profiles = [], grants = [];
  bool busy = false;
  String? error;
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
      final results = await Future.wait([
        widget.api.request('GET', 'patients'),
        widget.api.request('GET', 'family/delegations'),
      ]);
      if (mounted) {
        setState(() {
          profiles = results[0]['data'] as List;
          grants = results[1]['data'] as List;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'العائلة والتفويضات',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      for (final item in grants)
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${item['patient_name'] ?? item['patient_reference']}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${item['relationship']}',
                style: const TextStyle(color: accountMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              AccountBadge(
                delegationStatus(item as Map),
                warning: delegationStatus(item) != 'معتمد',
              ),
              const SizedBox(height: 12),
              AccountButton(
                label: 'عرض التفويض',
                secondary: true,
                onPressed: busy
                    ? null
                    : () => open(
                        PatientDelegationPage(
                          api: widget.api,
                          initial: Map<String, dynamic>.from(item),
                        ),
                      ),
              ),
            ],
          ),
        ),
      if (!busy && grants.isEmpty && error == null)
        const TheraEmptyState(
          title: 'لا توجد طلبات تفويض',
          description: 'أضف فردًا أو أرسل طلب رعاية لتتابع حالته هنا.',
          icon: Icons.family_restroom_rounded,
        ),
      AccountButton(
        key: const ValueKey('family_add'),
        label: 'إضافة فرد أو طلب تفويض',
        onPressed: busy
            ? null
            : () => open(PatientFamilyRequestPage(api: widget.api)),
      ),
      AccountButton(
        key: const ValueKey('family_profiles'),
        label: 'تبديل المستفيد',
        secondary: true,
        onPressed: busy
            ? null
            : () => open(
                PatientProfilesPage(api: widget.api, profiles: profiles),
              ),
      ),
    ],
  );
}

class PatientFamilyRequestPage extends StatefulWidget {
  const PatientFamilyRequestPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientFamilyRequestPage> createState() =>
      _PatientFamilyRequestPageState();
}

class _PatientFamilyRequestPageState extends State<PatientFamilyRequestPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(),
      reference = TextEditingController(),
      relationship = TextEditingController();
  DateTime? birth;
  PlatformFile? proof;
  bool guardian = true, busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    reference.dispose();
    relationship.dispose();
    super.dispose();
  }

  Future<void> pickProof() async {
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (selected == null) return;
      final size = await selected.length();
      if (size == null || size > 5 * 1024 * 1024 || size == 0) {
        throw Exception('اختر ملفًا متاح الحجم لا يتجاوز 5 MB');
      }
      if (mounted) {
        setState(() {
          proof = selected;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> submit() async {
    if (busy || formKey.currentState?.validate() != true) return;
    if (guardian && proof == null) {
      setState(() => error = 'اختر إثبات الولاية قبل الإرسال'.tr(context));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final fields = <String, String>{
        'kind': guardian ? 'guardian' : 'adult',
        'relationship': relationship.text.trim(),
        if (guardian) ...{
          'name': name.text.trim(),
          'birth_date': birth!.toIso8601String().split('T').first,
        } else
          'target_public_id': reference.text.trim(),
      };
      if (guardian) {
        await widget.api.upload(
          'family/delegations',
          fields,
          proof!.name,
          await proof!.readAsBytes(),
        );
      } else {
        await widget.api.request('POST', 'family/delegations', fields);
      }
      if (mounted) {
        TheraFeedback.success(
          context,
          message: 'تم إرسال طلب التفويض'.tr(context),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? requiredText(String? value, int max) =>
      value == null || value.trim().isEmpty
      ? 'هذا الحقل مطلوب'.tr(context)
      : value.trim().length > max
      ? 'القيمة أطول من الحد المسموح'.tr(context)
      : null;
  @override
  Widget build(BuildContext context) => TheraProfileForm(
    title: 'طلب رعاية أو تفويض',
    formKey: formKey,
    busy: busy,
    error: error,
    saveLabel: 'إرسال طلب الرعاية',
    saveKey: const ValueKey('family_submit'),
    onSave: submit,
    children: [
      TheraFieldLabel(
        label: 'نوع الطلب',
        child: DropdownButtonFormField<bool>(
          key: const ValueKey('family_kind'),
          initialValue: guardian,
          style: TheraProfileForm.inputStyle,
          items: [
            DropdownMenuItem(
              value: true,
              child: Text('ولاية قاصر'.tr(context)),
            ),
            DropdownMenuItem(
              value: false,
              child: Text('تفويض بالغ'.tr(context)),
            ),
          ],
          onChanged: (value) => setState(() {
            guardian = value ?? true;
            error = null;
          }),
        ),
      ),
      if (guardian) ...[
        TheraFieldLabel(
          label: 'اسم القاصر',
          child: TextFormField(
            key: const ValueKey('family_name'),
            controller: name,
            style: TheraProfileForm.inputStyle,
            validator: (v) => requiredText(v, 150),
          ),
        ),
        TheraFieldLabel(
          label: 'تاريخ الميلاد',
          child: FormField<DateTime>(
            key: ValueKey('family_birth_${birth?.toIso8601String()}'),
            initialValue: birth,
            validator: (_) =>
                birth == null ? 'اختر تاريخ الميلاد'.tr(context) : null,
            builder: (field) => InkWell(
              onTap: () async {
                final now = DateTime.now();
                final selected = await showDatePicker(
                  context: context,
                  initialDate:
                      birth ?? DateTime(now.year - 5, now.month, now.day),
                  firstDate: DateTime(now.year - 18, now.month, now.day + 1),
                  lastDate: DateTime(now.year, now.month, now.day - 1),
                );
                if (selected != null && mounted) {
                  setState(() => birth = selected);
                }
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  errorText: field.errorText,
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                  ),
                ),
                child: Text(
                  birth == null
                      ? 'اختيار تاريخ الميلاد'.tr(context)
                      : accountDate(birth),
                  style: TheraProfileForm.inputStyle,
                ),
              ),
            ),
          ),
        ),
        OutlinedButton(
          key: const ValueKey('family_proof'),
          onPressed: pickProof,
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xffeaf0fe),
            side: const BorderSide(color: Color(0xffb6c9ef)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(16),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Icon(
                  Icons.upload_file_outlined,
                  size: 24,
                  color: accountBlue,
                ),
                const SizedBox(height: 8),
                Text(
                  (proof?.name ?? 'اختيار إثبات الولاية').tr(context),
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                const Text(
                  'PDF / JPG / PNG · 5 MB',
                  style: TextStyle(fontSize: 11, color: accountMuted),
                ),
              ],
            ),
          ),
        ),
      ] else
        TheraFieldLabel(
          label: 'رقم ملف THERA الذي يشاركه صاحبه معك',
          child: TextFormField(
            key: const ValueKey('family_reference'),
            controller: reference,
            style: TheraProfileForm.inputStyle,
            textDirection: TextDirection.ltr,
            validator: (v) => requiredText(v, 30),
          ),
        ),
      TheraFieldLabel(
        label: 'صلة العلاقة',
        child: TextFormField(
          key: const ValueKey('family_relationship'),
          controller: relationship,
          style: TheraProfileForm.inputStyle,
          validator: (v) => requiredText(v, 100),
        ),
      ),
      const AccountNote(
        'يُفعّل الوصول بعد اعتماد الإثبات أو موافقة صاحب الملف.',
      ),
    ],
  );
}

class PatientDelegationPage extends StatefulWidget {
  const PatientDelegationPage({
    super.key,
    required this.api,
    required this.initial,
  });
  final PatientApi api;
  final Map<String, dynamic> initial;
  @override
  State<PatientDelegationPage> createState() => _PatientDelegationPageState();
}

class _PatientDelegationPageState extends State<PatientDelegationPage> {
  late Map<String, dynamic> grant = Map.of(widget.initial);
  bool busy = false;
  String? error;
  Future<void> decide(String action) async {
    final label = {
      'approve': 'موافقة لمدة 30 يومًا',
      'reject': 'رفض',
      'revoke': 'سحب التفويض',
    }[action]!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label.tr(context)),
        content: Text(
          (action == 'approve'
                  ? 'الموافقة تتيح إدارة الملف والحجز وقراءة السجل ومشاركته لمدة 30 يومًا، مع إمكانية السحب.'
                  : 'هل تريد تأكيد هذا الإجراء؟')
              .tr(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('تأكيد'.tr(context)),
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
      final result = await widget.api
          .request('PATCH', 'family/delegations/${grant['id']}', {
            'action': action,
            if (action == 'approve')
              'expires_at': DateTime.now()
                  .add(const Duration(days: 30))
                  .toUtc()
                  .toIso8601String(),
          });
      if (mounted) {
        setState(() {
          grant = {
            ...grant,
            ...Map<String, dynamic>.from(result['data'] as Map),
            'can_approve': false,
          };
        });
        TheraFeedback.success(
          context,
          message: 'تم تحديث طلب التفويض'.tr(context),
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'تفاصيل التفويض',
    busy: busy,
    error: error,
    children: [
      AccountCard(
        child: Column(
          children: [
            AccountValue(
              'الفرد',
              '${grant['patient_name'] ?? grant['patient_reference']}',
            ),
            AccountValue('الحالة', delegationStatus(grant)),
            AccountValue(
              'النوع',
              grant['kind'] == 'guardian' ? 'ولاية قاصر' : 'تفويض بالغ',
            ),
            AccountValue('صلة العلاقة', '${grant['relationship']}'),
            AccountValue('مقدم الطلب', '${grant['requester_name']}'),
            AccountValue(
              'الصلاحية',
              grant['expires_at'] == null
                  ? 'حسب قرار الاعتماد'
                  : accountDate(grant['expires_at']),
            ),
            if (grant['review_reason'] != null)
              AccountValue('ملاحظات المراجعة', '${grant['review_reason']}'),
          ],
        ),
      ),
      const AccountNote(
        'سحب التفويض يمنع الوصول اللاحق ويحفظ أثر الإجراءات السابقة.',
      ),
      if (grant['can_approve'] == true) ...[
        AccountButton(
          label: 'موافقة لمدة 30 يومًا',
          onPressed: busy ? null : () => decide('approve'),
        ),
        AccountButton(
          label: 'رفض',
          danger: true,
          onPressed: busy ? null : () => decide('reject'),
        ),
      ],
      if (['pending', 'approved'].contains(grant['status']))
        AccountButton(
          key: const ValueKey('delegation_revoke'),
          label: 'سحب التفويض',
          danger: true,
          onPressed: busy ? null : () => decide('revoke'),
        ),
      AccountButton(
        label: 'العودة للعائلة',
        secondary: true,
        onPressed: busy ? null : () => Navigator.pop(context),
      ),
    ],
  );
}

class PatientProfilesPage extends StatelessWidget {
  const PatientProfilesPage({
    super.key,
    required this.api,
    required this.profiles,
  });
  final PatientApi api;
  final List<dynamic> profiles;
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'تبديل المستفيد',
    children: [
      for (final profile in profiles)
        AccountLink(
          title: '${profile['name']}',
          subtitle: profile['is_self'] == true
              ? 'ملفي الشخصي'
              : 'ملف تحت رعايتي',
          icon: 'user-round',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PatientProfileHub(
                api: api,
                patient: Map<String, dynamic>.from(profile as Map),
              ),
            ),
          ),
        ),
      if (profiles.isEmpty)
        const TheraEmptyState(
          title: 'لا توجد ملفات متاحة',
          description: 'الملفات المعتمدة تظهر هنا بعد الموافقة.',
        ),
    ],
  );
}

class PatientProfileHub extends StatelessWidget {
  const PatientProfileHub({
    super.key,
    required this.api,
    required this.patient,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: '${patient['name']}',
    children: [
      AccountLink(
        title: 'أدويتي والتذكيرات',
        icon: 'bell',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PatientRemindersPage(api: api, patient: patient),
          ),
        ),
      ),
      AccountLink(
        title: 'مواعيدي',
        icon: 'calendar-days',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                PatientBookingsPage(api: api, patient: patient, initialTab: 1),
          ),
        ),
      ),
      AccountLink(
        title: 'السجل الصحي والمستندات',
        icon: 'shield-check',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PatientRecordsPage(api: api, patient: patient),
          ),
        ),
      ),
    ],
  );
}
