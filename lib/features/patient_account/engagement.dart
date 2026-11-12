import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../core/services/patient_api.dart';
import '../../core/services/patient_alerts.dart';
import 'bookings.dart';
import 'records.dart';

Future<void> openPatientNotification(
  BuildContext context,
  PatientApi api,
  String id,
) async {
  final response = await api.request('POST', 'notifications/$id/read');
  final data = response['data'] as Map;
  final patient = {
    'public_id': data['patient_public_id'],
    'name': data['patient_name'],
  };
  if (data['target_type'] == 'appointment') {
    final record = await api.request(
      'GET',
      'patients/${patient['public_id']}/appointments/${data['target_id']}',
    );
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AppointmentPage(
            api: api,
            patient: patient,
            initial: Map<String, dynamic>.from(record['data'] as Map),
          ),
        ),
      );
    }
  } else if (context.mounted) {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PatientRecordsPage(api: api, patient: patient),
      ),
    );
  }
}

class PatientNotificationsPage extends StatefulWidget {
  const PatientNotificationsPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientNotificationsPage> createState() =>
      _PatientNotificationsPageState();
}

class _PatientNotificationsPageState extends State<PatientNotificationsPage> {
  List<dynamic> rows = [];
  String? error;
  bool busy = false;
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
    final r = await widget.api.request('GET', 'notifications');
    if (mounted) {
      setState(() => rows = r['data'] as List);
    }
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const PatientText('الإشعارات'),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          PatientText(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        OutlinedButton(
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enable(true)),
          child: const PatientText('تفعيل إشعارات الهاتف'),
        ),
        TextButton(
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enable(false)),
          child: const PatientText('إيقاف إشعارات الهاتف'),
        ),
        if (rows.isEmpty && !busy) const PatientText('لا توجد إشعارات بعد'),
        for (final row in rows)
          Card(
            child: ListTile(
              leading: Icon(
                row['read_at'] == null
                    ? Icons.notifications_active
                    : Icons.notifications_none,
              ),
              title: PatientText(
                row['kind'] == 'medical_document'
                    ? 'مستند طبي متاح'
                    : 'تحديث على الموعد',
              ),
              subtitle: PatientText(
                '${row['patient_name']}\n${DateTime.parse(row['created_at'] as String).toLocal()}',
              ),
              onTap: busy
                  ? null
                  : () => run(() async {
                      await openPatientNotification(
                        context,
                        widget.api,
                        row['id'].toString(),
                      );
                      final r = await widget.api.request(
                        'GET',
                        'notifications',
                      );
                      if (mounted) {
                        setState(() => rows = r['data'] as List);
                      }
                    }),
            ),
          ),
      ],
    ),
  );
}

class PatientRemindersPage extends StatefulWidget {
  const PatientRemindersPage({
    super.key,
    required this.api,
    required this.patient,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  @override
  State<PatientRemindersPage> createState() => _PatientRemindersPageState();
}

class _PatientRemindersPageState extends State<PatientRemindersPage> {
  List<dynamic> rows = [], prescriptions = [];
  String? error;
  bool busy = false;
  String get path => 'patients/${widget.patient['public_id']}';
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
    final r = await Future.wait([
      widget.api.request('GET', '$path/reminders'),
      widget.api.request('GET', '$path/records'),
    ]);
    if (mounted) {
      setState(() {
        rows = r[0]['data'] as List;
        prescriptions = (r[1]['data'] as List)
            .where(
              (row) =>
                  row['type'] == 'prescription' && row['corrected_by'] == null,
            )
            .toList();
      });
    }
  });
  Future<void> add(Map? prescription) async {
    final title = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const PatientText('إضافة تذكير شخصي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PatientText('التذكير لا يعدل الوصفة أو الجرعة المعتمدة.'),
            TextField(
              controller: title,
              decoration: InputDecoration(labelText: 'اسم التذكير'.tr(context)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const PatientText('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, title.text.trim()),
            child: const PatientText('اختيار الوقت'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;
    await run(() async {
      await widget.api.request('POST', '$path/reminders', {
        'title': name,
        'time':
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        'timezone': tz.local.name,
        'enabled': true,
        if (prescription != null) 'prescription_id': prescription['id'],
      });
      final r = await widget.api.request('GET', '$path/reminders');
      if (mounted) {
        setState(() => rows = r['data'] as List);
      }
      await PatientAlerts.instance.syncReminders();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: PatientText('أدوية وتذكيرات ${widget.patient['name']}'),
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
          'الوصفات المعتمدة',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        for (final prescription in prescriptions)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PatientText('${prescription['doctor_name']}'),
                  PatientText('${prescription['display_text']}'),
                  TextButton(
                    onPressed: busy ? null : () => add(prescription as Map),
                    child: const PatientText('إضافة تذكير لهذه الوصفة'),
                  ),
                ],
              ),
            ),
          ),
        OutlinedButton(
          onPressed: busy ? null : () => add(null),
          child: const PatientText('إضافة تذكير شخصي'),
        ),
        FilledButton(
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enableReminders(true)),
          child: const PatientText('تفعيل تذكيرات هذا الجهاز'),
        ),
        TextButton(
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enableReminders(false)),
          child: const PatientText('إيقاف التذكيرات على هذا الجهاز'),
        ),
        const PatientText(
          'التذكيرات تقريبية حسب سماح النظام. عند انتهاء التفويض، افتح التطبيق لمزامنة صلاحية التذكيرات.',
        ),
        for (final row in rows)
          Card(
            child: ListTile(
              title: PatientText('${row['title']}'),
              subtitle: PatientText('${row['time']} — ${row['timezone']}'),
              trailing: IconButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        final r = await widget.api.request(
                          'DELETE',
                          '$path/reminders/${row['id']}',
                        );
                        if (mounted) {
                          setState(() => rows = r['data'] as List);
                        }
                        await PatientAlerts.instance.syncReminders();
                      }),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ),
      ],
    ),
  );
}
