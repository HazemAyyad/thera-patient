import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_api_exception.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';

class PatientRecordsPage extends StatefulWidget {
  const PatientRecordsPage({
    super.key,
    required this.api,
    required this.patient,
    this.consentsOnly = false,
    this.diagnosticKind,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  final bool consentsOnly;
  final String? diagnosticKind;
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
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString().replaceFirst('Exception: ', '');
          if (e is PatientApiException &&
              [401, 403, 404].contains(e.statusCode)) {
            records = [];
            consents = [];
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> load() => run(() async {
    final data = await Future.wait([
      if (!widget.consentsOnly)
        widget.api.request(
          'GET',
          '$path/records?page=$page${widget.diagnosticKind == null ? '' : '&diagnostic_kind=${widget.diagnosticKind}'}',
        ),
      if (widget.diagnosticKind == null || widget.consentsOnly)
        widget.api.request('GET', '$path/consents'),
    ]);
    if (mounted) {
      setState(() {
        if (!widget.consentsOnly) {
          records = data[0]['data'] as List;
          lastPage = (data[0]['meta']['last_page'] as num).toInt();
        }
        if (widget.diagnosticKind == null || widget.consentsOnly) {
          consents = data.last['data'] as List;
        }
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
    if (busy) return;
    Map<String, dynamic>? doctor;
    if (existing == null) {
      doctor = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => PatientConsentDoctorPage(api: widget.api),
        ),
      );
      if (doctor == null || !mounted) return;
    }
    if (!mounted) return;
    final action = existing != null ? 'revoke' : 'grant';
    final label = existing != null ? 'سحب الموافقة' : 'منح الموافقة';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label.tr(context)),
        content: Text(
          existing != null
              ? 'سيُمنع الطبيب من الوصول اللاحق إلى سجلك السابق.'.tr(context)
              : '${doctor!['name']}\n${'اختيار الطبيب يمنحه قراءة سجلك السابق كاملًا لمدة 30 يومًا. تستطيع سحب الموافقة فورًا.'.tr(context)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(label.tr(context)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await run(() async {
      final result = await widget.api.request('POST', '$path/consents', {
        'doctor_id': existing?['doctor_id'] ?? doctor!['id'],
        'action': action,
      });
      if (mounted) {
        setState(() => consents = result['data'] as List);
        TheraFeedback.success(
          context,
          message:
              (existing != null
                      ? 'تم سحب موافقة مشاركة السجل'
                      : 'تم تحديث مشاركة السجل')
                  .tr(context),
        );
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
  Widget build(BuildContext context) => widget.consentsOnly
      ? TheraAccountPage(
          title: 'مشاركة السجل',
          busy: busy,
          error: error,
          onRetry: load,
          onRefresh: load,
          children: [
            AccountNote('${'المستفيد'.tr(context)}: ${widget.patient['name']}'),
            for (final c in consents)
              AccountCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${c['doctor_name']}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const AccountValue('النطاق', 'السجل السابق كاملًا'),
                    AccountValue('حتى', accountDate(c['expires_at'])),
                    AccountBadge(
                      c['revoked_at'] != null
                          ? 'الموافقة مسحوبة'
                          : (DateTime.tryParse(
                                  c['expires_at']?.toString() ?? '',
                                )?.isAfter(DateTime.now()) ??
                                false)
                          ? 'مشاركة مفعّلة'
                          : 'منتهية الصلاحية',
                      warning:
                          c['revoked_at'] != null ||
                          !(DateTime.tryParse(
                                c['expires_at']?.toString() ?? '',
                              )?.isAfter(DateTime.now()) ??
                              false),
                    ),
                    if (c['revoked_at'] == null) ...[
                      const SizedBox(height: 12),
                      AccountButton(
                        key: ValueKey('consent_revoke_${c['doctor_id']}'),
                        label: 'سحب الموافقة',
                        danger: true,
                        onPressed: busy ? null : () => consent(c as Map),
                      ),
                    ],
                  ],
                ),
              ),
            if (!busy && consents.isEmpty && error == null)
              const TheraEmptyState(
                title: 'لا توجد مشاركات للسجل',
                description:
                    'يمكنك منح طبيب صلاحية قراءة سجلك السابق ثم سحبها.',
                icon: Icons.shield_outlined,
              ),
            const AccountNote('قراءة سجلك السابق تتطلب موافقتك. يمكنك سحبها.'),
            AccountButton(
              key: const ValueKey('consent_grant'),
              label: 'مشاركة السجل مع طبيب',
              onPressed: busy ? null : () => consent(null),
            ),
            AccountButton(
              label: 'العودة للسجل',
              secondary: true,
              onPressed: busy
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => PatientRecordsPage(
                          api: widget.api,
                          patient: widget.patient,
                        ),
                      ),
                    ),
            ),
          ],
        )
      : TheraAccountPage(
          title: widget.diagnosticKind == null
              ? 'السجل الصحي'
              : 'طلبات الفحص والنتائج',
          busy: busy,
          error: error,
          onRetry: load,
          onRefresh: load,
          children: [
            AccountNote('${'المستفيد'.tr(context)}: ${widget.patient['name']}'),
            if (widget.diagnosticKind == null)
              AccountButton(
                label: 'أنقذ حياتي — الملخص الصحي',
                secondary: true,
                onPressed: busy ? null : emergency,
              ),
            if (widget.diagnosticKind == null)
              AccountButton(
                label: 'إدارة مشاركة السجل',
                secondary: true,
                onPressed: busy
                    ? null
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => PatientRecordsPage(
                              api: widget.api,
                              patient: widget.patient,
                              consentsOnly: true,
                            ),
                          ),
                        );
                        if (mounted) load();
                      },
              ),
            Text(
              (widget.diagnosticKind == null
                      ? 'الزيارات والمستندات المعتمدة'
                      : 'طلبات الطبيب والتقارير المعتمدة')
                  .tr(context),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (!busy && records.isEmpty && error == null)
              const TheraEmptyState(
                title: 'لا توجد مستندات معتمدة أو زيارات مغلقة بعد',
                description: 'المستندات المتاحة لهذا المستفيد ستظهر هنا.',
                icon: Icons.folder_open_rounded,
              ),
            for (final record in records)
              AccountCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${record['title']}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    AccountValue('الطبيب', '${record['doctor_name']}'),
                    AccountValue('التاريخ', accountDate(record['date'])),
                    AccountValue('الإصدار', '${record['version']}'),
                    if (record['corrected_by'] != null)
                      const AccountNote('توجد نسخة مصححة لاحقة لهذا المستند'),
                    if (record['display_text'] != null)
                      SelectableText(
                        '${record['display_text']}',
                        style: const TextStyle(fontSize: 13, height: 1.8),
                      ),
                    const SizedBox(height: 12),
                    AccountButton(
                      label: 'مشاركة المستند',
                      secondary: true,
                      onPressed: busy ? null : () => share(record as Map),
                    ),
                    const SizedBox(height: 12),
                    AccountButton(
                      label: 'تنزيل المستند',
                      secondary: true,
                      onPressed: busy
                          ? null
                          : () => share(record as Map, save: true),
                    ),
                  ],
                ),
              ),
            if (lastPage > 1)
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
                    child: Text('السابق'.tr(context)),
                  ),
                  Text('$page / $lastPage'),
                  TextButton(
                    onPressed: busy || page >= lastPage
                        ? null
                        : () {
                            page++;
                            load();
                          },
                    child: Text('التالي'.tr(context)),
                  ),
                ],
              ),
          ],
        );
}

class PatientConsentDoctorPage extends StatefulWidget {
  const PatientConsentDoctorPage({super.key, required this.api});
  final PatientApi api;
  @override
  State<PatientConsentDoctorPage> createState() =>
      _PatientConsentDoctorPageState();
}

class _PatientConsentDoctorPageState extends State<PatientConsentDoctorPage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> doctors = [];
  int page = 1, lastPage = 1;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request(
        'GET',
        'doctors?q=${Uri.encodeQueryComponent(search.text.trim())}&page=$page',
      );
      final unique = <dynamic, Map<String, dynamic>>{};
      for (final row in result['data'] as List) {
        final doctor = Map<String, dynamic>.from(row['doctor'] as Map);
        unique[doctor['id']] = doctor;
      }
      if (mounted) {
        setState(() {
          doctors = unique.values.toList();
          lastPage = (result['meta']?['last_page'] as num?)?.toInt() ?? 1;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'اختيار الطبيب',
    busy: busy,
    error: error,
    onRetry: load,
    children: [
      TextField(
        key: const ValueKey('consent_doctor_search'),
        controller: search,
        onSubmitted: (_) {
          page = 1;
          load();
        },
        decoration: InputDecoration(
          hintText: 'البحث عن طبيب'.tr(context),
          suffixIcon: IconButton(
            tooltip: 'البحث'.tr(context),
            onPressed: busy
                ? null
                : () {
                    page = 1;
                    load();
                  },
            icon: const Icon(Icons.search),
          ),
        ),
      ),
      for (final doctor in doctors)
        AccountLink(
          key: ValueKey('consent_doctor_${doctor['id']}'),
          title: '${doctor['name']}',
          icon: 'stethoscope',
          onTap: busy ? null : () => Navigator.pop(context, doctor),
        ),
      if (!busy && doctors.isEmpty && error == null)
        const TheraEmptyState(
          title: 'لا يوجد أطباء مطابقون',
          description: 'جرّب البحث باسم آخر.',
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
    ],
  );
}
