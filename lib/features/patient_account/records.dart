import '../../core/shared_widgets/patient_panel.dart';
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/patient_api.dart';

class PatientRecordsPage extends StatefulWidget {
  const PatientRecordsPage({
    super.key,
    required this.api,
    required this.patient,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  @override
  State<PatientRecordsPage> createState() => _PatientRecordsPageState();
}

class _PatientRecordsPageState extends State<PatientRecordsPage> {
  List<dynamic> records = [], consents = [];
  bool busy = false;
  String? error;
  int page = 1, lastPage = 1;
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
    final data = await Future.wait([
      widget.api.request('GET', '$path/records?page=$page'),
      widget.api.request('GET', '$path/consents'),
    ]);
    if (mounted) {
      setState(() {
        records = data[0]['data'] as List;
        lastPage = (data[0]['meta']['last_page'] as num).toInt();
        consents = data[1]['data'] as List;
      });
    }
  });
  Future<void> share(Map record, {bool save = false}) => run(() async {
    final report = record['type'] == 'report';
    var bytes = await widget.api.download(
      report
          ? '$path/reports/${record['id']}/file'
          : '$path/records/${record['type']}/${record['id']}/pdf',
    );
    final mime = report
        ? (record['file_mime'] as String? ?? 'application/pdf')
        : 'application/pdf';
    final filename =
        'THERA-${record['type']}-${record['id']}.${mime == 'image/png' ? 'png' : (mime == 'image/jpeg' ? 'jpg' : 'pdf')}';
    if (save) {
      await FilePicker.saveFile(
        fileName: filename,
        bytes: bytes,
        mimeType: mime,
      );
    } else {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: mime, name: filename)],
          fileNameOverrides: [filename],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    }
  });
  Future<void> consent(Map? existing) async {
    if (existing != null) {
      await run(() async {
        await widget.api.request('POST', '$path/consents', {
          'doctor_id': existing['doctor_id'],
          'action': 'revoke',
        });
        final data = await widget.api.request('GET', '$path/consents');
        if (mounted) {
          setState(() => consents = data['data'] as List);
        }
      });
      return;
    }
    await run(() async {
      final response = await widget.api.request('GET', 'doctors');
      final doctors = <int, Map>{};
      for (final item in response['data'] as List) {
        final doctor = item['doctor'] as Map;
        doctors[(doctor['id'] as num).toInt()] = doctor;
      }
      if (!mounted) return;
      final id = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const PatientText('مشاركة السجل الكامل 30 يومًا'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: PatientText(
                'اختيار الطبيب يمنحه قراءة سجلك السابق. تستطيع سحب الموافقة فورًا.',
              ),
            ),
            for (final doctor in doctors.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, doctor['id'] as int),
                child: PatientText('${doctor['name']}'),
              ),
          ],
        ),
      );
      if (id == null) return;
      final data = await widget.api.request('POST', '$path/consents', {
        'doctor_id': id,
        'action': 'grant',
      });
      if (mounted) {
        setState(() => consents = data['data'] as List);
      }
    });
  }

  Future<void> emergency() => run(() async {
    final response = await widget.api.request('GET', '$path/profile');
    if (!mounted) return;
    final data = response['data'] as Map;
    final health = data['health_information'] as Map? ?? {};
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: PatientText('الملخص الصحي — ${data['name']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PatientText(
                'بيانات أدخلها المريض أو المفوض، وتحتاج تأكيدًا طبيًا.',
              ),
              PatientText(
                'فصيلة الدم: ${health['blood_group'] ?? 'غير مسجلة'}\nالحساسيات: ${health['allergies'] ?? 'غير مسجلة'}\nالأدوية الشخصية: ${health['medications'] ?? 'غير مسجلة'}\nجهة اتصال الطوارئ: ${health['emergency_contact'] ?? 'غير مسجلة'}',
              ),
              const PatientText(
                'هذه الشاشة ملخص داخل الحساب ولا ترسل بلاغ إسعاف.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const PatientText('إغلاق'),
          ),
        ],
      ),
    );
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: PatientText('سجل ${widget.patient['name']}'),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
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
        OutlinedButton.icon(
          onPressed: busy ? null : emergency,
          icon: const Icon(Icons.health_and_safety),
          label: const PatientText('أنقذ حياتي — الملخص الصحي'),
        ),
        FilledButton.icon(
          onPressed: busy ? null : () => consent(null),
          icon: const Icon(Icons.privacy_tip),
          label: const PatientText('مشاركة السجل مع طبيب'),
        ),
        for (final c in consents)
          PatientPanel(
            child: ListTile(
              title: PatientText('${c['doctor_name']}'),
              subtitle: PatientText(
                c['revoked_at'] != null
                    ? 'الموافقة مسحوبة'
                    : 'الموافقة حتى ${DateTime.parse(c['expires_at'] as String).toLocal()}',
              ),
              trailing: c['revoked_at'] == null
                  ? TextButton(
                      onPressed: busy ? null : () => consent(c as Map),
                      child: const PatientText('سحب'),
                    )
                  : null,
            ),
          ),
        const SizedBox(height: 16),
        const PatientText(
          'الزيارات والمستندات المعتمدة',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        if (records.isEmpty && !busy)
          const PatientText('لا توجد مستندات معتمدة أو زيارات مغلقة بعد'),
        for (final record in records)
          PatientPanel(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PatientText(
                    '${record['title']}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  PatientText(
                    '${record['doctor_name']} — ${DateTime.parse(record['date'] as String).toLocal()}\nالإصدار ${record['version']}',
                  ),
                  if (record['corrected_by'] != null)
                    const PatientText('توجد نسخة مصححة لاحقة لهذا المستند'),
                  SelectableText('${record['display_text'] ?? ''}'),
                  TextButton.icon(
                    onPressed: busy ? null : () => share(record as Map),
                    icon: const Icon(Icons.share),
                    label: const PatientText('مشاركة المستند'),
                  ),
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => share(record as Map, save: true),
                    icon: const Icon(Icons.download),
                    label: const PatientText('تنزيل المستند'),
                  ),
                ],
              ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: busy || page <= 1
                  ? null
                  : () {
                      page--;
                      load();
                    },
              child: const PatientText('السابق'),
            ),
            PatientText('$page / $lastPage'),
            TextButton(
              onPressed: busy || page >= lastPage
                  ? null
                  : () {
                      page++;
                      load();
                    },
              child: const PatientText('التالي'),
            ),
          ],
        ),
      ],
    ),
  );
}
