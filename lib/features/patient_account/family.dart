import '../../core/shared_widgets/patient_panel.dart';
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/patient_api.dart';
import 'bookings.dart';
import 'records.dart';
import 'engagement.dart';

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
    final data = await Future.wait([
      widget.api.request('GET', 'patients'),
      widget.api.request('GET', 'family/delegations'),
    ]);
    if (mounted) {
      setState(() {
        profiles = data[0]['data'] as List;
        grants = data[1]['data'] as List;
      });
    }
  });
  Future<void> add() async {
    final guardian = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const PatientText('نوع طلب الرعاية'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, true),
            child: const PatientText('ولاية قاصر — اعتماد إثبات من الإدارة'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, false),
            child: const PatientText('تفويض بالغ — موافقة صاحب الملف'),
          ),
        ],
      ),
    );
    if (guardian == null || !mounted) return;
    final name = TextEditingController(),
        reference = TextEditingController(),
        birth = TextEditingController(),
        relationship = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: PatientText(guardian ? 'طلب ولاية ورعاية' : 'طلب تفويض بالغ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PatientText(
                'الوصول إلى السجل والحجز والمشاركة لا يتاح قبل اعتماد التفويض، ويمكن سحبه.',
              ),
              TextField(
                controller: relationship,
                decoration: InputDecoration(labelText: 'العلاقة'.tr(context)),
              ),
              if (guardian) ...[
                TextField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: 'اسم القاصر'.tr(context),
                  ),
                ),
                TextField(
                  controller: birth,
                  decoration: InputDecoration(
                    labelText: 'تاريخ الميلاد YYYY-MM-DD'.tr(context),
                  ),
                ),
              ] else
                TextField(
                  controller: reference,
                  decoration: InputDecoration(
                    labelText: 'رقم ملف THERA الذي يشاركه صاحبه معك'.tr(
                      context,
                    ),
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
            child: PatientText(
              guardian ? 'اختيار إثبات الولاية' : 'إرسال الطلب',
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await run(() async {
      final fields = {
        'kind': guardian ? 'guardian' : 'adult',
        'relationship': relationship.text.trim(),
        if (guardian) ...{
          'name': name.text.trim(),
          'birth_date': birth.text.trim(),
        } else
          'target_public_id': reference.text.trim(),
      };
      if (guardian) {
        final proof = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        );
        if (proof == null) return;
        final size = await proof.length();
        if (size == null || size > 5 * 1024 * 1024) {
          throw Exception('اختر ملفًا متاح الحجم لا يتجاوز 5 MB');
        }
        await widget.api.upload(
          'family/delegations',
          fields,
          proof.name,
          await proof.readAsBytes(),
        );
      } else {
        await widget.api.request('POST', 'family/delegations', fields);
      }
      final result = await widget.api.request('GET', 'family/delegations');
      if (mounted) {
        setState(() => grants = result['data'] as List);
      }
    });
  }

  Future<void> decide(Map grant, String action) => run(() async {
    await widget.api.request('PATCH', 'family/delegations/${grant['id']}', {
      'action': action,
      if (action == 'approve')
        'expires_at': DateTime.now()
            .add(const Duration(days: 30))
            .toUtc()
            .toIso8601String(),
    });
    final data = await Future.wait([
      widget.api.request('GET', 'patients'),
      widget.api.request('GET', 'family/delegations'),
    ]);
    if (mounted) {
      setState(() {
        profiles = data[0]['data'] as List;
        grants = data[1]['data'] as List;
      });
    }
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const PatientText('ملفي والأسرة'),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: busy ? null : add,
      child: const Icon(Icons.person_add),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          PatientText(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const PatientText(
          'اختر المستفيد النشط',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        for (final profile in profiles)
          PatientPanel(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: PatientText('${profile['name']}'),
              subtitle: PatientText(
                profile['is_self'] == true ? 'ملفي الشخصي' : 'ملف تحت رعايتي',
              ),
              trailing: const Icon(Icons.chevron_left),
              onTap: busy
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => PatientProfileHub(
                          api: widget.api,
                          patient: Map<String, dynamic>.from(profile as Map),
                        ),
                      ),
                    ),
            ),
          ),
        const SizedBox(height: 24),
        const PatientText(
          'طلبات التفويض',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        if (grants.isEmpty) const PatientText('لا توجد طلبات'),
        for (final grant in grants)
          PatientPanel(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PatientText(
                    '${grant['patient_name'] ?? grant['patient_reference']} — ${grant['relationship']}',
                  ),
                  PatientText('مقدم الطلب: ${grant['requester_name']}'),
                  PatientText(
                    'الحالة: ${{'pending': 'بانتظار الموافقة', 'approved': 'موافق عليه', 'rejected': 'مرفوض', 'revoked': 'مسحوب'}[grant['status']] ?? grant['status']}',
                  ),
                  if (grant['expires_at'] != null)
                    PatientText(
                      'حتى ${DateTime.parse(grant['expires_at'] as String).toLocal()}',
                    ),
                  if (grant['review_reason'] != null)
                    PatientText('${grant['review_reason']}'),
                  if (grant['can_approve'] == true) ...[
                    const PatientText(
                      'الموافقة تتيح إدارة الملف والحجز وقراءة السجل ومشاركته لمدة 30 يومًا، مع إمكانية السحب.',
                    ),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => decide(grant as Map, 'approve'),
                      child: const PatientText('موافقة لمدة 30 يومًا'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => decide(grant as Map, 'reject'),
                      child: const PatientText('رفض'),
                    ),
                  ],
                  if (['pending', 'approved'].contains(grant['status']))
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => decide(grant as Map, 'revoke'),
                      child: const PatientText('سحب الطلب أو التفويض'),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 80),
      ],
    ),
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: PatientText('المستفيد: ${patient['name']}')),
    body: ListView(
      children: [
        ListTile(
          title: const PatientText('أدويتي والتذكيرات'),
          leading: const Icon(Icons.medication),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PatientRemindersPage(api: api, patient: patient),
            ),
          ),
        ),
        ListTile(
          title: const PatientText('الأطباء والحجز والمواعيد'),
          leading: const Icon(Icons.calendar_month),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PatientBookingsPage(api: api, patient: patient),
            ),
          ),
        ),
        ListTile(
          title: const PatientText('السجل الصحي والمستندات'),
          leading: const Icon(Icons.folder_shared),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PatientRecordsPage(api: api, patient: patient),
            ),
          ),
        ),
      ],
    ),
  );
}
