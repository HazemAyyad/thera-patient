import 'package:flutter/foundation.dart' show kIsWeb;
import 'booking_widgets.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';

import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/services/patient_alerts.dart';
import '../lab/diagnostic_requests.dart';
import '../pharmacy/pharmacy_requests.dart';
import 'bookings.dart';
import 'records.dart';

Future<void> openPatientNotification(
  BuildContext context,
  PatientApi api,
  String id,
) async {
  if (id.startsWith('reminder:')) {
    final profiles = (await api.request('GET', 'patients'))['data'] as List;
    for (final profile in profiles) {
      final reminders =
          (await api.request(
                'GET',
                "patients/${profile['public_id']}/reminders",
              ))['data']
              as List;
      if (reminders.any(
        (row) => "reminder:${row['id']}" == id && row['enabled'] == true,
      )) {
        if (context.mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PatientRemindersPage(
                api: api,
                patient: Map<String, dynamic>.from(profile),
                focusId: int.parse(id.substring(9)),
              ),
            ),
          );
        }
        return;
      }
    }
    return;
  }
  final response = await api.request('POST', 'notifications/$id/read');
  final data = response['data'] as Map;
  final patient = {
    'public_id': data['patient_public_id'],
    'name': data['patient_name'],
  };
  final target = data['target_type'];
  if (target == 'diagnostic_request' || target == 'pharmacy_request') {
    final pharmacy = target == 'pharmacy_request';
    final resource = pharmacy ? 'pharmacy-requests' : 'diagnostic-requests';
    final record = await api.request(
      'GET',
      'patients/${patient['public_id']}/$resource/${data['target_id']}',
    );
    if (!context.mounted) return;
    final initial = Map<String, dynamic>.from(record['data'] as Map);
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => pharmacy
            ? PharmacyStatusPage(api: api, patient: patient, initial: initial)
            : DiagnosticTrackingPage(
                api: api,
                patient: patient,
                initial: initial,
              ),
      ),
    );
  } else if (target == 'appointment') {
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
        builder: (_) => PatientRecordsPage(
          api: api,
          patient: patient,
          document:
              const {
                    'visit',
                    'prescription',
                    'order',
                    'report',
                    'referral',
                  }.contains(target) &&
                  data['target_id'] is int
              ? (type: target as String, id: data['target_id'] as int)
              : null,
        ),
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
  bool pushEnabled = false;
  int page = 1, lastPage = 1;
  List<dynamic> rows = [];
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted && context.mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> load() => run(() async {
    final r = await widget.api.request('GET', 'notifications?page=$page');
    final enabled =
        await widget.api.storage.read(key: 'thera_push_enabled') == 'true';
    if (mounted) {
      setState(() {
        rows = r['data'] as List;
        lastPage = (r['meta']?['last_page'] as num?)?.toInt() ?? 1;
        pushEnabled = enabled;
      });
    }
  });
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'مركز الإشعارات',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      if (!kIsWeb)
        AccountButton(
          label: pushEnabled ? 'إيقاف إشعارات الهاتف' : 'تفعيل إشعارات الهاتف',
          secondary: true,
          onPressed: busy
              ? null
              : () => run(() async {
                  final next = !pushEnabled;
                  await PatientAlerts.instance.enable(next);
                  if (mounted && context.mounted) {
                    setState(() => pushEnabled = next);
                    TheraFeedback.success(
                      context,
                      message:
                          (next ? 'تم تفعيل الإشعارات' : 'تم إيقاف الإشعارات')
                              .tr(context),
                    );
                  }
                }),
        ),
      if (rows.isEmpty && !busy && error == null)
        const TheraEmptyState(
          title: 'لا توجد إشعارات بعد',
          description: 'تحديثات مواعيدك ومستنداتك ستظهر هنا.',
          icon: Icons.notifications_none_rounded,
        ),
      for (final row in rows)
        AccountLink(
          title: switch (row['kind']) {
            'medical_document' => switch (row['target_type']) {
              'visit' => 'ملخص الزيارة متاح',
              'prescription' => 'وصفة طبية جديدة',
              'order' => 'طلب فحص جديد',
              'report' => 'تقرير جديد متاح',
              'referral' => 'إحالة أو متابعة جديدة',
              _ => 'مستند طبي متاح',
            },
            'appointment_updated' => 'تحديث على الموعد',
            'diagnostic_offer' => 'موعد فحص بانتظار تأكيدك',
            'diagnostic_reviewed' => 'راجع الطبيب نتيجة الفحص',
            'laboratory_result' => 'نتيجة المختبر متاحة',
            'radiology_result' => 'تقرير الأشعة متاح',
            'pharmacy_quote' => 'عرض الصيدلية بانتظار موافقتك',
            'pharmacy_unavailable' => 'الكميات المطلوبة غير متوفرة',
            'pharmacy_partial' => 'تم صرف جزء من الوصفة',
            'pharmacy_dispensed' => 'تم صرف الوصفة بالكامل',
            _ => 'تحديث على الطلب',
          },
          subtitle:
              '${row['patient_name']} · #${row['target_id']} · ${accountDate(row['created_at'], time: true)}',
          icon: row['read_at'] == null
              ? 'bell'
              : row['target_type'] == 'appointment' ||
                    row['kind'] == 'diagnostic_offer'
              ? 'calendar-days'
              : 'file-text',
          onTap: busy
              ? null
              : () => run(() async {
                  await openPatientNotification(
                    context,
                    widget.api,
                    row['id'].toString(),
                  );
                  final response = await widget.api.request(
                    'GET',
                    'notifications?page=$page',
                  );
                  if (mounted) setState(() => rows = response['data'] as List);
                }),
        ),
      if (lastPage > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: busy || page == 1
                  ? null
                  : () {
                      page--;
                      load();
                    },
              child: Text('السابق'.tr(context)),
            ),
            Text('$page / $lastPage'),
            TextButton(
              onPressed: busy || page == lastPage
                  ? null
                  : () {
                      page++;
                      load();
                    },
              child: Text('التالي'.tr(context)),
            ),
          ],
        ),
      const AccountNote(
        'عند فتح الإشعار، يتحقق التطبيق من المستفيد والصلاحية.',
      ),
    ],
  );
}

class PatientRemindersPage extends StatefulWidget {
  final int? focusId;
  const PatientRemindersPage({
    this.focusId,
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
  List<dynamic> rows = [], prescriptions = [], previous = [], orders = [];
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
      widget.api.request('GET', '$path/records?section=documents'),
      widget.api.request('GET', '$path/pharmacy-requests'),
    ]);
    final docs = List.of(r[1]['data'] as List);
    for (var page = 2; page <= (r[1]['meta']?['last_page'] ?? 1); page++) {
      final next = await widget.api.request(
        'GET',
        '$path/records?section=documents&page=$page',
      );
      docs.addAll(next['data'] as List);
    }
    if (mounted) {
      setState(() {
        rows = r[0]['data'] as List;
        final index = rows.indexWhere((r) => r['id'] == widget.focusId);
        if (index > 0) rows.insert(0, rows.removeAt(index));
        orders = (r[2]['data'] as List)
            .where((o) => (o['dispensings'] as List).isNotEmpty)
            .toList();
        prescriptions = docs
            .where(
              (r) => r['type'] == 'prescription' && r['corrected_by'] == null,
            )
            .toList();
        previous = docs
            .where(
              (r) => r['type'] == 'prescription' && r['corrected_by'] != null,
            )
            .toList();
      });
    }
  });
  Future<void> add(Map? prescription, {Map? reminder, String? medicine}) async {
    final title = TextEditingController(
      text: reminder?['title'] as String? ?? medicine,
    );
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
      initialTime: reminder == null
          ? TimeOfDay.now()
          : TimeOfDay(
              hour: int.parse((reminder['time'] as String).split(':')[0]),
              minute: int.parse((reminder['time'] as String).split(':')[1]),
            ),
    );
    if (time == null) return;
    await run(() async {
      await widget.api.request(
        reminder == null ? 'POST' : 'PUT',
        reminder == null
            ? '$path/reminders'
            : '$path/reminders/${reminder['id']}',
        {
          'title': name,
          'time':
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
          'timezone':
              reminder?['timezone'] ??
              (await FlutterTimezone.getLocalTimezone()).identifier,
          'enabled': reminder?['enabled'] ?? true,
          if (prescription != null) 'prescription_id': prescription['id'],
        },
      );
      final r = await widget.api.request('GET', '$path/reminders');
      if (mounted) {
        setState(() => rows = r['data'] as List);
      }
      await PatientAlerts.instance.syncReminders();
      if (mounted) {
        TheraFeedback.success(context, message: 'تم حفظ التذكير'.tr(context));
      }
    });
  }

  Future<void> change(Map row, String action) async {
    if (action == 'delete' &&
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('حذف التذكير وسجل جرعاته؟'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('حذف'),
                  ),
                ],
              ),
            ) !=
            true) {
      return;
    }
    if (!mounted) return;
    await run(() async {
      final url = '$path/reminders/${row['id']}';
      final response = action == 'delete'
          ? await widget.api.request('DELETE', url)
          : action == 'toggle'
          ? await widget.api.request('PUT', url, {
              'title': row['title'],
              'time': row['time'].toString().substring(0, 5),
              'timezone': row['timezone'],
              'enabled': row['enabled'] != true,
            })
          : await widget.api.request('PUT', '$url/dose', {
              'date': row['today'],
              'status': action,
            });
      if (mounted) setState(() => rows = response['data'] as List);
      if (action == 'toggle' || action == 'delete') {
        await PatientAlerts.instance.syncReminders();
      }
    });
  }

  void openPrescription(int id) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PatientRecordsPage(
        api: widget.api,
        patient: widget.patient,
        document: (type: 'prescription', id: id),
      ),
    ),
  );

  Widget reminderCard(Map row) {
    final enabled = row['enabled'] == true;
    final history = row['history'] as List? ?? [];
    return AccountCard(
      child: Material(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${row['title']}'),
              subtitle: Text("يوميًا · ${row['time']} · ${row['timezone']}"),
              value: enabled,
              onChanged: busy ? null : (_) => change(row, 'toggle'),
            ),
            if (row['prescription_id'] case final int id)
              TextButton(
                onPressed: () => openPrescription(id),
                child: Text('عرض الوصفة الأصلية RX-$id'),
              ),
            if (enabled) ...[
              AccountValue(
                'جرعة اليوم',
                row['dose_status'] == 'taken'
                    ? 'أخذتها'
                    : row['dose_status'] == 'missed'
                    ? 'فاتتني'
                    : 'لم تُسجّل',
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in const {
                    'taken': 'أخذتها',
                    'missed': 'فاتتني',
                  }.entries)
                    ChoiceChip(
                      label: Text(option.value),
                      selected: row['dose_status'] == option.key,
                      onSelected: busy
                          ? null
                          : (value) =>
                                change(row, value ? option.key : 'clear'),
                    ),
                ],
              ),
            ],
            if (history.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('سجل الجرعات'),
                children: [
                  for (final entry in history)
                    AccountValue(
                      "${entry['date']} · ${entry['time']}",
                      entry['status'] == 'taken' ? 'أخذتها' : 'فاتتني',
                    ),
                ],
              ),
            Row(
              children: [
                TextButton(
                  onPressed: busy ? null : () => add(null, reminder: row),
                  child: const Text('تعديل'),
                ),
                TextButton(
                  onPressed: busy ? null : () => change(row, 'delete'),
                  child: const Text('حذف'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'أدويتي',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      BookingIdentity(patient: widget.patient),
      AccountButton(
        label: 'إضافة تذكير شخصي',
        onPressed: busy ? null : () => add(null),
      ),
      const AccountNote(
        'التذكير الشخصي لا يغيّر وصفة الطبيب. سجّل الجرعة بنفسك، واضغط على اختيارك مرة ثانية لإلغائه.',
      ),
      if (kIsWeb)
        const AccountNote(
          'يمكنك حفظ المواعيد هنا. تنبيهات الجهاز متاحة في تطبيق أندرويد.',
        ),
      if (!kIsWeb) ...[
        AccountButton(
          label: 'تفعيل تذكيرات هذا الجهاز',
          secondary: true,
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enableReminders(true)),
        ),
        TextButton(
          onPressed: busy
              ? null
              : () => run(() => PatientAlerts.instance.enableReminders(false)),
          child: const Text('إيقاف التذكيرات على هذا الجهاز'),
        ),
      ],
      for (final row in rows.where((r) => r['enabled'] == true))
        reminderCard(row),
      if (rows.any((r) => r['enabled'] != true))
        ExpansionTile(
          title: const Text('التذكيرات المتوقفة'),
          children: [
            for (final row in rows.where((r) => r['enabled'] != true))
              reminderCard(row),
          ],
        ),
      if (orders.isNotEmpty)
        const Text(
          'الأدوية المصروفة',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      for (final order in orders)
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final batch in (order['dispensings'] as List).reversed) ...[
                Text(
                  "${batch['department_name'] ?? order['department']['name']} · ${accountDate(batch['at'])}",
                ),
                for (final line in batch['lines'])
                  AccountValue(
                    "${line['alternative']?['alternative'] ?? line['name']}",
                    "المصروف ${line['quantity']}",
                  ),
              ],
              AccountButton(
                secondary: true,
                label: order['status'] == 'partial'
                    ? 'تفاصيل الصرف وطلب المتبقي'
                    : 'تفاصيل الصرف',
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PharmacyStatusPage(
                        api: widget.api,
                        patient: widget.patient,
                        initial: order,
                      ),
                    ),
                  );
                  if (mounted) await load();
                },
              ),
            ],
          ),
        ),
      if (prescriptions.isNotEmpty)
        const Text(
          'الوصفات المعتمدة',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      for (final rx in prescriptions)
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("RX-${rx['id']} · ${rx['doctor_name']}"),
              for (final item in rx['content']?['items'] ?? []) ...[
                const Divider(),
                Text(
                  "${item['name']} ${item['strength'] ?? ''}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final field in const {
                  'dose': 'الجرعة',
                  'frequency': 'التكرار',
                  'duration': 'المدة',
                  'instructions': 'التعليمات',
                }.entries)
                  if (item[field.key] != null)
                    AccountValue(field.value, item[field.key].toString()),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => add(rx, medicine: item['name']?.toString()),
                  child: const Text('إضافة تذكير لهذا الدواء'),
                ),
              ],
              AccountButton(
                label: 'عرض الوصفة الأصلية',
                secondary: true,
                onPressed: () => openPrescription(rx['id']),
              ),
            ],
          ),
        ),
      if (previous.isNotEmpty)
        ExpansionTile(
          title: const Text('إصدارات الوصفات السابقة'),
          children: [
            for (final rx in previous)
              ListTile(
                title: Text("RX-${rx['id']} · ${rx['doctor_name']}"),
                onTap: () => openPrescription(rx['id']),
              ),
          ],
        ),
    ],
  );
}
