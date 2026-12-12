import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/shared_widgets/custom_button.dart';
import '../../core/shared_widgets/custom_button_with_radial_gradiant.dart';
import '../../core/theming/styles.dart';
import '../medicine/widgets/container_of_medicine_details.dart';
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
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
  Future<void> add(Map? prescription, {Map? reminder}) async {
    final title = TextEditingController(text: reminder?['title'] as String?);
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
          'timezone': tz.local.name,
          'enabled': true,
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

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 24.w),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CustomButtonWithRadialGradiant(
                  onPressed: busy ? null : () => add(null),
                  width: 157.w,
                  height: 38.h,
                  hasImage: true,
                  text: 'إضافة موعد دواء جديد'.tr(context),
                ),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: PatientText(
                          'متابعة الأدوية',
                          style: TextStyles.font18Weight700Black,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 27.h),
            PatientText(
              'المستفيد: ${widget.patient['name']}',
              style: TextStyles.font13Weight400LightenGrey,
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) TheraMessage(message: error!),
            Align(
              alignment: Alignment.centerRight,
              child: PatientText(
                'الأدوية الموصوفة',
                style: TextStyles.font15Weight700Black,
              ),
            ),
            SizedBox(height: 24.h),
            for (final prescription in prescriptions) ...[
              ContainerOfMedicineDetails(
                title: '${prescription['doctor_name']}',
                body: '${prescription['display_text']}',
                readOnly: true,
              ),
              TextButton(
                onPressed: busy ? null : () => add(prescription as Map),
                child: const PatientText('إضافة تذكير لهذه الوصفة'),
              ),
              SizedBox(height: 16.h),
            ],
            for (final row in rows) ...[
              ContainerOfMedicineDetails(
                title: '${row['title']}',
                body: 'تذكير شخصي'.tr(context),
                time: '${row['time']} — ${row['timezone']}',
                onEdit: busy ? null : () => add(null, reminder: row as Map),
                onDelete: busy
                    ? null
                    : () => run(() async {
                        final result = await widget.api.request(
                          'DELETE',
                          '$path/reminders/${row['id']}',
                        );
                        if (mounted) {
                          setState(() => rows = result['data'] as List);
                        }
                        await PatientAlerts.instance.syncReminders();
                        if (mounted && context.mounted) {
                          TheraFeedback.success(
                            context,
                            message: 'تم حذف التذكير'.tr(context),
                          );
                        }
                      }),
              ),
              SizedBox(height: 16.h),
            ],
            CustomButton(
              text: 'تفعيل تذكيرات هذا الجهاز'.tr(context),
              onPressed: busy
                  ? null
                  : () =>
                        run(() => PatientAlerts.instance.enableReminders(true)),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => run(
                      () => PatientAlerts.instance.enableReminders(false),
                    ),
              child: const PatientText('إيقاف التذكيرات على هذا الجهاز'),
            ),
            const PatientText(
              'التذكيرات تقريبية حسب سماح النظام. عند انتهاء التفويض، افتح التطبيق لمزامنة صلاحية التذكيرات.',
            ),
          ],
        ),
      ),
    ),
  );
}
