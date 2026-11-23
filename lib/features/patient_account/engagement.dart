import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/shared_widgets/custom_button.dart';
import '../../core/shared_widgets/custom_button_with_radial_gradiant.dart';
import '../../core/theming/colors.dart';
import '../../core/theming/styles.dart';
import '../medicine/widgets/container_of_medicine_details.dart';
import '../../core/shared_widgets/patient_panel.dart';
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
          PatientPanel(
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
            if (error != null)
              PatientText(
                error!,
                style: const TextStyle(color: AppColors.redColor),
              ),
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
