import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_api_exception.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../lab/diagnostic_requests.dart';
import '../pharmacy/pharmacy_requests.dart';
import 'booking_widgets.dart';
import 'booking_flow.dart';
import '../home_screen/home_destinations.dart';
import '../lab/diagnostic_directory.dart';

class PatientRecordsPage extends StatefulWidget {
  const PatientRecordsPage({
    super.key,
    required this.api,
    required this.patient,
    this.consentsOnly = false,
    this.diagnosticKind,
    this.resultsOnly = false,
    this.document,
    this.preview = false,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  final bool consentsOnly;
  final bool preview;
  final String? diagnosticKind;
  final bool resultsOnly;
  final ({String type, int id})? document;
  @override
  State<PatientRecordsPage> createState() => _PatientRecordsPageState();
}

class _PatientRecordsPageState extends State<PatientRecordsPage> {
  List<dynamic> records = [], consents = [];
  bool busy = false;
  String? error;
  String section = 'all';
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
    final document = widget.document;
    if (document != null) {
      final response = await widget.api.request(
        'GET',
        '$path/records/${document.type}/${document.id}',
      );
      if (mounted) setState(() => records = [response['data']]);
      return;
    }
    final includeConsents =
        widget.consentsOnly ||
        (!widget.resultsOnly && widget.diagnosticKind == null);
    final recordsUrl = Uri(
      path: '$path/records',
      queryParameters: {
        'page': '$page',
        if (widget.diagnosticKind != null)
          'diagnostic_kind': widget.diagnosticKind!,
        if (widget.resultsOnly) 'section': 'results',
        if (section != 'all') 'section': section,
      },
    ).toString();
    final data = await Future.wait([
      if (!widget.consentsOnly) widget.api.request('GET', recordsUrl),
      if (includeConsents) widget.api.request('GET', '$path/consents'),
    ]);
    if (mounted) {
      setState(() {
        if (!widget.consentsOnly) {
          records = data[0]['data'] as List;
          lastPage = (data[0]['meta']['last_page'] as num).toInt();
        }
        if (includeConsents) {
          consents = data.last['data'] as List;
        }
      });
    }
  });

  void openPage(Widget page) {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  void openDocument(Map row, {bool preview = false}) {
    if (row['type'] == 'diagnostic_result' || row['type'] == 'dispensing') {
      openCareEntry(row);
      return;
    }
    openPage(
      PatientRecordsPage(
        api: widget.api,
        patient: widget.patient,
        document: (type: row['type'] as String, id: row['id'] as int),
        preview: preview,
      ),
    );
  }

  Future<void> openDestination(Map row) => run(() async {
    final doctor = row['target_doctor_id'];
    final facility = row['target_facility_id'];
    final target = doctor == null
        ? 'facility_id=$facility'
        : 'doctor_id=$doctor';
    final response = await widget.api.request('GET', 'doctors?$target');
    if (!mounted) return;
    final services = (response['data'] as List)
        .cast<Map<String, dynamic>>()
        .where(
          (service) => doctor == null
              ? service['facility']['id'] == facility
              : service['doctor']['id'] == doctor,
        )
        .toList();
    if (services.isEmpty) {
      setState(
        () => error = 'لا توجد خدمات متاحة للحجز لدى هذه الجهة حاليًا.'.tr(
          context,
        ),
      );
      return;
    }
    openPage(
      doctor == null
          ? HomeFacilityPage(
              api: widget.api,
              patient: widget.patient,
              facility: services.first['facility'] as Map<String, dynamic>,
            )
          : PatientBookingFlowPage(
              api: widget.api,
              patient: widget.patient,
              initialServices: services,
              suggestedDate: DateTime.tryParse(
                row['content']?['due_date'] as String? ?? '',
              ),
            ),
    );
  });

  Widget timelineRow(Map row) => AccountLink(
    title: row['title'] as String,
    icon: row['type'] == 'visit' ? 'calendar' : 'file-text',
    subtitle: [
      accountDate(row['date']),
      row['target_name'] ?? row['doctor_name'] ?? row['provider'],
      row['reference'],
      if (row['version'] != null && row['version'] != 1) 'v${row['version']}',
    ].whereType<String>().join(' · '),
    onTap: busy ? null : () => openDocument(row),
  );

  List<Widget> documentActions(Map row) {
    final related = row['related'] as List? ?? [];
    final current = row['corrected_by'] == null;
    return [
      if (!widget.preview) ...[
        if (current &&
            row['type'] == 'referral' &&
            (row['target_doctor_id'] != null ||
                row['target_facility_id'] != null)) ...[
          const AccountNote(
            'لا يتم الحجز تلقائيًا. اختر الخدمة والموعد ثم أكّد الحجز.',
          ),
          AccountButton(
            label: row['kind'] == 'followup'
                ? 'حجز موعد متابعة'
                : 'متابعة الحجز',
            onPressed: busy ? null : () => openDestination(row),
          ),
        ],
        if (current &&
            row['type'] == 'prescription' &&
            !related.any((r) => r['type'] == 'dispensing'))
          AccountButton(
            label: 'إرسال إلى صيدلية',
            onPressed: busy
                ? null
                : () => openPage(
                    PatientPharmacyPage(
                      api: widget.api,
                      patient: widget.patient,
                      prescriptionId: row['id'] as int,
                    ),
                  ),
          ),
        if (current &&
            row['type'] == 'order' &&
            row['kind'] != null &&
            !related.any(
              (r) => r['type'] == 'diagnostic_result' || r['type'] == 'report',
            ))
          AccountButton(
            label: 'اختيار جهة الفحص',
            onPressed: busy
                ? null
                : () => openPage(
                    DiagnosticDirectoryPage(
                      api: widget.api,
                      patient: widget.patient,
                      orderId: row['id'] as int,
                      type: row['kind'] == 'lab'
                          ? DiagnosticType.laboratory
                          : DiagnosticType.radiology,
                    ),
                  ),
          ),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            (row['type'] == 'visit'
                    ? 'مستندات هذه الزيارة'
                    : 'مرتبط بهذا المستند')
                .tr(context),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final item in related) timelineRow(item as Map),
        ],
        const SizedBox(height: 12),
        AccountButton(
          label: 'معاينة المستند',
          secondary: true,
          onPressed: busy ? null : () => openDocument(row, preview: true),
        ),
      ],
    ];
  }

  Future<void> openCareEntry(Map entry) async {
    final dispensing = entry['type'] == 'dispensing';
    await run(() async {
      final request = dispensing ? 'pharmacy-requests' : 'diagnostic-requests';
      final result = await widget.api.request(
        'GET',
        '$path/$request/${entry['id']}',
      );
      if (!mounted) return;
      final initial = Map<String, dynamic>.from(result['data'] as Map);
      if (dispensing
          ? (initial['dispensings'] as List?)?.isNotEmpty != true
          : initial['result'] == null) {
        throw StateError('هذا المستند غير متاح حاليًا.'.tr(context));
      }
      final page = dispensing
          ? PharmacyStatusPage(
              api: widget.api,
              patient: widget.patient,
              initial: initial,
            )
          : DiagnosticTrackingPage(
              api: widget.api,
              patient: widget.patient,
              initial: initial,
            );
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
    });
  }

  Future<void> share(Map record, {bool save = false}) => run(() async {
    final report = record['type'] == 'report';
    final filePath = report
        ? '$path/reports/${record['id']}/file'
        : '$path/records/${record['type']}/${record['id']}/pdf';
    final bytes = kIsWeb && !report
        ? base64Decode(
            (await widget.api.request(
                  'GET',
                  '$filePath?format=base64',
                ))['data']['pdf_base64']
                as String,
          )
        : await widget.api.download(filePath);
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
          title: widget.document != null
              ? widget.preview
                    ? 'معاينة المستند'
                    : switch (widget.document!.type) {
                        'visit' => 'تفاصيل الزيارة',
                        'referral' => 'الإحالة والمتابعة',
                        'prescription' => 'الوصفة الطبية',
                        'order' => 'طلب الفحص',
                        'report' => 'تفاصيل التقرير',
                        _ => 'تفاصيل المستند',
                      }
              : widget.resultsOnly
              ? 'النتائج والتقارير'
              : widget.diagnosticKind == null
              ? 'السجل الصحي'
              : 'طلبات الفحص والنتائج',
          busy: busy,
          error: error,
          onRetry: load,
          onRefresh: load,
          children: [
            BookingIdentity(patient: widget.patient),
            if (widget.document == null &&
                !widget.resultsOnly &&
                widget.diagnosticKind == null)
              AccountLink(
                title: 'النتائج والتقارير',
                icon: 'file-text',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => PatientRecordsPage(
                      api: widget.api,
                      patient: widget.patient,
                      resultsOnly: true,
                    ),
                  ),
                ),
              ),
            if (widget.document == null &&
                !widget.resultsOnly &&
                widget.diagnosticKind == null)
              AccountButton(
                label: 'أنقذ حياتي — الملخص الصحي',
                secondary: true,
                onPressed: busy ? null : emergency,
              ),
            if (widget.document == null &&
                !widget.resultsOnly &&
                widget.diagnosticKind == null)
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
            if (widget.document == null &&
                !widget.resultsOnly &&
                widget.diagnosticKind == null)
              Wrap(
                spacing: 6,
                children: [
                  for (final item in const {
                    'all': 'الكل',
                    'visits': 'الزيارات',
                    'documents': 'المستندات',
                    'referrals': 'الإحالات والمتابعات',
                  }.entries)
                    ChoiceChip(
                      label: Text(item.value.tr(context)),
                      selected: section == item.key,
                      showCheckmark: false,
                      onSelected: busy
                          ? null
                          : (_) {
                              setState(() {
                                section = item.key;
                                page = 1;
                                records = [];
                                lastPage = 1;
                              });
                              load();
                            },
                    ),
                ],
              ),
            if (widget.document == null)
              Text(
                (widget.resultsOnly
                        ? 'النتائج والتقارير المنشورة'
                        : widget.diagnosticKind == null
                        ? 'الزيارات والمستندات والرعاية'
                        : 'طلبات الطبيب والتقارير المعتمدة')
                    .tr(context),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (!busy && records.isEmpty && error == null)
              const TheraEmptyState(
                title: 'لا توجد مستندات معتمدة أو زيارات مغلقة بعد',
                description: 'المستندات المتاحة لهذا المستفيد ستظهر هنا.',
                icon: Icons.folder_open_rounded,
              ),
            for (final record in records)
              if (widget.document == null &&
                  (record['visit_id'] != null ||
                      record['type'] == 'diagnostic_result' ||
                      record['type'] == 'dispensing'))
                timelineRow(record as Map)
              else
                AccountCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.preview) ...[
                        Text(
                          'THERA',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                letterSpacing: 3,
                              ),
                        ),
                        const Divider(),
                        AccountValue(
                          'المستفيد',
                          '${record['patient_name'] ?? widget.patient['name']}',
                        ),
                        AccountValue(
                          'رقم المستند',
                          '${record['type'].toString().toUpperCase()}-${record['id']}',
                        ),
                      ],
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
                      if (widget.document != null)
                        ...documentActions(record as Map),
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
