import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../patient_account/booking_widgets.dart';
import '../patient_account/bookings.dart';
import '../patient_account/records.dart';
import '../pharmacy/pharmacy_requests.dart';

String _statusLabel(Object? status) => switch (status) {
  'pending' => 'بانتظار المراجعة',
  'needs_information' => 'يحتاج استكمالًا',
  'accepted' => 'مقبول',
  'rejected' => 'مرفوض',
  'in_progress' => 'قيد التنفيذ',
  'completed' => 'مكتمل',
  _ => 'حالة غير معروفة',
};

String _requestsPath(Map<String, dynamic> patient) =>
    'patients/${patient['public_id']}/diagnostic-requests';

class DiagnosticExaminationPage extends StatelessWidget {
  const DiagnosticExaminationPage({
    super.key,
    required this.api,
    required this.patient,
    required this.department,
    required this.exam,
    this.examinations = const [],
    required this.recordKind,
    this.orderId,
    required this.acceptsInternalOrders,
  });

  final PatientApi api;
  final Map<String, dynamic> patient, department, exam;
  final int? orderId;
  final List<Map<String, dynamic>> examinations;
  final String recordKind;
  final bool acceptsInternalOrders;

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'الخدمة الطبية',
    children: [
      BookingIdentity(patient: patient),
      Text('${exam['name']}', style: Theme.of(context).textTheme.titleLarge),
      AccountCard(
        child: Column(
          children: [
            AccountValue('الجهة المنفّذة', '${department['name']}'),
            const AccountValue('السعر', 'يؤكّد من الجهة'),
            const AccountValue('الموعد', 'بعد مراجعة الطلب'),
          ],
        ),
      ),
      Text(
        'متطلبات الخدمة'.tr(context),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (exam['requires_order'] == true)
        const AccountNote('هذا الفحص يتطلب طلبًا طبيًا.'),
      if (exam['instructions'] case final String instructions
          when instructions.trim().isNotEmpty)
        Text(instructions),
      AccountButton(
        key: const ValueKey('diagnostic_start_request'),
        label: 'متابعة الطلب',
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => _DiagnosticRequestForm(
              api: api,
              patient: patient,
              department: department,
              exam: exam,
              examinations: examinations,
              recordKind: recordKind,
              orderId: orderId,
              acceptsInternalOrders: acceptsInternalOrders,
            ),
          ),
        ),
      ),
    ],
  );
}

class _DiagnosticRequestForm extends StatefulWidget {
  const _DiagnosticRequestForm({
    required this.api,
    required this.patient,
    this.department,
    this.exam,
    this.recordKind,
    this.orderId,
    this.acceptsInternalOrders = false,
    this.existing,
    this.original,
    this.examinations = const [],
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final Map<String, dynamic>? department, exam, existing, original;
  final List<Map<String, dynamic>> examinations;
  final int? orderId;
  final String? recordKind;
  final bool acceptsInternalOrders;

  @override
  State<_DiagnosticRequestForm> createState() => _DiagnosticRequestFormState();
}

class _DiagnosticRequestFormState extends State<_DiagnosticRequestForm> {
  final formKey = GlobalKey<FormState>();
  final notes = TextEditingController();
  final requestKey = bookingRequestKey();
  final selectedExtras = <int>{};
  late String source =
      widget.original?['source'] as String? ??
      (widget.orderId != null && widget.acceptsInternalOrders
          ? 'internal'
          : widget.exam?['requires_order'] == true
          ? (widget.acceptsInternalOrders ? 'internal' : 'external')
          : 'direct');
  late bool completing = widget.existing != null;
  List<Map<String, dynamic>>? orders;
  String? orderError, error, filename;
  Uint8List? fileBytes;
  int? orderId;
  bool busy = false, loadingOrders = false, pickingFile = false;

  @override
  void initState() {
    super.initState();
    if (!completing && source == 'internal') {
      loadOrders();
    }
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> loadOrders() async {
    if (loadingOrders) return;
    setState(() {
      loadingOrders = true;
      orderError = null;
    });
    final available = <Map<String, dynamic>>[];
    try {
      int lastPage = 1;
      for (var page = 1; page <= lastPage && mounted; page++) {
        final result = await widget.api.request(
          'GET',
          'patients/${widget.patient['public_id']}/records?diagnostic_kind=${widget.recordKind}&page=$page',
        );
        for (final row in result['data'] as List) {
          if (row['type'] == 'order' && row['corrected_by'] == null) {
            available.add(Map<String, dynamic>.from(row as Map));
          }
        }
        lastPage = (result['meta']['last_page'] as num).toInt();
      }
      if (mounted) {
        setState(() {
          orders = available;
          if (available.any((row) => row['id'] == widget.orderId)) {
            orderId = widget.orderId;
          }
        });
      }
    } catch (exception) {
      if (mounted) setState(() => orderError = exception.toString());
    } finally {
      if (mounted) setState(() => loadingOrders = false);
    }
  }

  Future<void> pickFile() async {
    setState(() => pickingFile = true);
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );
      if (selected == null || !mounted) return;
      final size = await selected.length();
      if (!mounted) return;
      if (size == null || size <= 0 || size > 5 * 1024 * 1024) {
        setState(
          () => error = 'اختر صورة أو PDF بحجم لا يتجاوز 5 MB'.tr(context),
        );
        return;
      }
      final bytes = await selected.readAsBytes();
      if (!mounted) return;
      setState(() {
        fileBytes = bytes;
        filename = selected.name;
        error = null;
      });
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => pickingFile = false);
    }
  }

  Future<void> submit() async {
    if (busy || pickingFile || formKey.currentState?.validate() != true) return;
    final attaching = (completing || source == 'external') && fileBytes != null;
    if (!completing && source == 'external' && !attaching) {
      setState(() => error = 'أرفق الطلب الطبي قبل الإرسال.'.tr(context));
      return;
    }
    if (completing && notes.text.trim().isEmpty && !attaching) {
      setState(() => error = 'أضف ملاحظة أو أرفق مستندًا.'.tr(context));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final base = _requestsPath(widget.patient);
    final path = completing ? '$base/${widget.existing!['id']}/complete' : base;
    final fields = <String, dynamic>{
      if (completing)
        'revision': widget.existing!['revision']
      else ...{
        'request_key': requestKey,
        if (selectedExtras.isNotEmpty)
          'additional_ids': selectedExtras.toList(),
        if (widget.original != null) ...{
          'original_request_id': widget.original!['id'],
          'approve_alternate': 1,
        },
        'department_id': widget.department!['id'],
        'examination_id': widget.exam!['id'],
        'source': source,
        if (source == 'internal') 'order_id': orderId,
      },
      if (notes.text.trim().isNotEmpty) 'notes': notes.text.trim(),
    };
    try {
      final response = attaching
          ? await widget.api.upload(
              path,
              {
                for (final field in fields.entries)
                  if (field.key != 'additional_ids')
                    field.key: '${field.value}',
                for (final (index, id) in selectedExtras.indexed)
                  'additional_ids[$index]': '$id',
              },
              filename!,
              fileBytes!,
            )
          : await widget.api.request('POST', path, fields);
      if (!mounted) return;
      final record = Map<String, dynamic>.from(response['data'] as Map);
      if (completing) {
        Navigator.of(context).pop(record);
      } else {
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(
            builder: (_) => DiagnosticTrackingPage(
              api: widget.api,
              patient: widget.patient,
              initial: record,
            ),
          ),
        );
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraProfileForm(
    title: completing ? 'استكمال الطلب' : 'إنشاء طلب فحص',
    formKey: formKey,
    busy: busy || pickingFile,
    error: error,
    saveLabel: completing ? 'إعادة إرسال للمراجعة' : 'إرسال الطلب للمراجعة',
    saveKey: const ValueKey('diagnostic_submit_request'),
    onSave: submit,
    children: [
      BookingIdentity(patient: widget.patient),
      if (completing) ...[
        const AccountBadge('يحتاج استكمالًا', warning: true),
        AccountCard(child: Text('${widget.existing!['response_note'] ?? ''}')),
      ] else ...[
        if (widget.original != null)
          AccountNote(
            '${'طلب بديل عن'.tr(context)} ${widget.original!['reference']}',
          )
        else
          DropdownButtonFormField<String>(
            key: const ValueKey('diagnostic_source'),
            initialValue: source,
            isExpanded: true,
            decoration: InputDecoration(labelText: 'مصدر الطلب'.tr(context)),
            items: [
              if (widget.exam!['requires_order'] != true)
                DropdownMenuItem(
                  value: 'direct',
                  child: Text('طلب مباشر'.tr(context)),
                ),
              if (widget.acceptsInternalOrders)
                DropdownMenuItem(
                  value: 'internal',
                  child: Text('طلب من داخل THERA'.tr(context)),
                ),
              DropdownMenuItem(
                value: 'external',
                child: Text('طلب طبي من خارج THERA'.tr(context)),
              ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      source = value;
                      selectedExtras.clear();
                    });
                    if (source == 'internal' && orders == null) loadOrders();
                  },
          ),
        AccountCard(
          child: Column(
            children: [
              AccountValue('الجهة', '${widget.department!['name']}'),
              AccountValue('الفحص', '${widget.exam!['name']}'),
            ],
          ),
        ),
        for (final extra in widget.examinations)
          if (extra['id'] != widget.exam!['id'] &&
              (source != 'direct' || extra['requires_order'] != true))
            CheckboxListTile(
              title: Text('${extra['name']}'),
              subtitle: Text('إضافة فحص لنفس الطلب'.tr(context)),
              value: selectedExtras.contains(extra['id']),
              onChanged:
                  busy ||
                      (selectedExtras.length >= 9 &&
                          !selectedExtras.contains(extra['id']))
                  ? null
                  : (value) => setState(() {
                      if (value == true) {
                        selectedExtras.add(extra['id'] as int);
                      } else {
                        selectedExtras.remove(extra['id']);
                      }
                    }),
            ),
        if (source == 'internal') ...[
          if (loadingOrders) const LinearProgressIndicator(),
          if (orderError != null) ...[
            TheraMessage(message: orderError!),
            TextButton(
              onPressed: loadOrders,
              child: Text('إعادة المحاولة'.tr(context)),
            ),
          ],
          DropdownButtonFormField<int>(
            key: const ValueKey('diagnostic_linked_order'),
            isExpanded: true,
            initialValue: orderId,
            decoration: InputDecoration(
              labelText: 'مستند الطلب المرتبط'.tr(context),
            ),
            items: [
              for (final order in orders ?? <Map<String, dynamic>>[])
                DropdownMenuItem<int>(
                  value: (order['id'] as num).toInt(),
                  child: Text(
                    '${order['doctor_name']} · #${order['id']}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            validator: (value) =>
                value == null ? 'اختر طلبًا طبيًا معتمدًا'.tr(context) : null,
            onChanged: busy || loadingOrders || widget.original != null
                ? null
                : (value) => setState(() => orderId = value),
          ),
        ],
      ],
      if (completing || source == 'external')
        AccountButton(
          key: const ValueKey('diagnostic_attach_order'),
          label: filename ?? 'إرفاق طلب أو مستند',
          secondary: true,
          onPressed: busy || pickingFile ? null : pickFile,
        ),
      const AccountNote(
        'سيُرسل الطلب والمرفق المحدد إلى الجهة المختارة للمراجعة.',
      ),
      TextFormField(
        key: const ValueKey('diagnostic_notes'),
        controller: notes,
        enabled: !busy,
        minLines: 2,
        maxLines: 4,
        maxLength: 1000,
        decoration: InputDecoration(
          labelText: 'ملاحظات للجهة · اختياري'.tr(context),
        ),
      ),
    ],
  );
}

class PatientDiagnosticRequestsPage extends StatefulWidget {
  const PatientDiagnosticRequestsPage({
    super.key,
    required this.api,
    required this.patient,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;

  @override
  State<PatientDiagnosticRequestsPage> createState() =>
      _PatientDiagnosticRequestsPageState();
}

class _PatientDiagnosticRequestsPageState
    extends State<PatientDiagnosticRequestsPage> {
  List<Map<String, dynamic>> records = [];
  bool busy = true;
  String? error;
  int page = 1, lastPage = 1;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({int? nextPage}) async {
    setState(() {
      busy = true;
      error = null;
    });
    final target = nextPage ?? page;
    try {
      final result = await widget.api.request(
        'GET',
        '${_requestsPath(widget.patient)}?page=$target',
      );
      if (!mounted) return;
      setState(() {
        records = (result['data'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        page = target;
        lastPage = (result['meta']['last_page'] as num).toInt();
      });
    } catch (exception) {
      if (mounted) {
        setState(() {
          records = [];
          error = exception.toString();
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(Map<String, dynamic> record) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DiagnosticTrackingPage(
          api: widget.api,
          patient: widget.patient,
          initial: record,
        ),
      ),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'طلباتي',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      BookingIdentity(patient: widget.patient),
      AccountButton(
        label: 'طلبات الصيدلية',
        secondary: true,
        onPressed: busy
            ? null
            : () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => PatientPharmacyPage(
                    api: widget.api,
                    patient: widget.patient,
                    tracking: true,
                  ),
                ),
              ),
      ),
      if (!busy && error == null && records.isEmpty)
        const TheraEmptyState(
          title: 'لا توجد طلبات فحص',
          description: 'تظهر طلبات المختبر والأشعة التي أرسلتها هنا.',
        ),
      for (final record in records)
        AccountLink(
          key: ValueKey('diagnostic_request_${record['id']}'),
          title: '${record['examination_name']} · ${record['reference']}',
          subtitle: _statusLabel(record['status']),
          icon: 'file-text',
          onTap: () => open(record),
        ),
      if (lastPage > 1 && !busy)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: page > 1 ? () => load(nextPage: page - 1) : null,
              child: Text('السابق'.tr(context)),
            ),
            Text('$page / $lastPage'),
            TextButton(
              onPressed: page < lastPage
                  ? () => load(nextPage: page + 1)
                  : null,
              child: Text('التالي'.tr(context)),
            ),
          ],
        ),
    ],
  );
}

class DiagnosticTrackingPage extends StatefulWidget {
  const DiagnosticTrackingPage({
    super.key,
    required this.api,
    required this.patient,
    required this.initial,
    this.versionsOnly = false,
  });

  final bool versionsOnly;
  final PatientApi api;
  final Map<String, dynamic> patient, initial;

  @override
  State<DiagnosticTrackingPage> createState() => _DiagnosticTrackingPageState();
}

class _DiagnosticTrackingPageState extends State<DiagnosticTrackingPage> {
  late Map<String, dynamic> record = widget.initial;
  bool busy = false, available = true;
  String? error;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request(
        'GET',
        '${_requestsPath(widget.patient)}/${record['id']}',
      );
      if (mounted) {
        setState(() {
          record = Map<String, dynamic>.from(result['data'] as Map);
          available = true;
        });
      }
    } catch (exception) {
      if (mounted) {
        setState(() {
          available = false;
          error = exception.toString();
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> complete() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => _DiagnosticRequestForm(
          api: widget.api,
          patient: widget.patient,
          existing: record,
        ),
      ),
    );
    if (mounted) {
      if (result != null) setState(() => record = result);
      await refresh();
    }
  }

  Future<void> openAppointment() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _DiagnosticAppointmentPage(
          api: widget.api,
          patient: widget.patient,
          initial: record,
        ),
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> openRequest(int id) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await widget.api.request(
        'GET',
        '${_requestsPath(widget.patient)}/$id',
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => DiagnosticTrackingPage(
            api: widget.api,
            patient: widget.patient,
            initial: Map<String, dynamic>.from(response['data'] as Map),
          ),
        ),
      );
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && error == null) await refresh();
  }

  Future<void> alternate(Map option) async {
    final department = Map<String, dynamic>.from(option['department'] as Map);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('جهة بديلة للفحص'.tr(context)),
        content: Text(
          "${department['name']}\n${option['name']} · ${record['reference']}\n${option['instructions'] ?? ''}\n${'يظل الطلب الأصلي محفوظًا. راجع البيانات قبل الإرسال، ولن يُنقل أي مرفق تلقائيًا. التنفيذ بعد موافقة الجهة البديلة.'.tr(context)}",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text('العودة للطلب الأصلي'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text('مراجعة الطلب البديل'.tr(context)),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _DiagnosticRequestForm(
          api: widget.api,
          patient: widget.patient,
          original: record,
          department: department,
          exam: Map<String, dynamic>.from(option),
          recordKind: record['department']['type'] == 'laboratory'
              ? 'lab'
              : 'radiology',
          orderId: record['doctor_diagnostic_order_id'] as int?,
          acceptsInternalOrders: record['source'] == 'internal',
        ),
      ),
    );
    if (mounted) await refresh();
  }

  String itemStatus(Map item) {
    if (item['reviewed'] == true) return 'راجعه الطبيب';
    if ((item['version'] as int? ?? 0) > 1) return 'تقرير مصحح';
    if (item['version'] == 1) return 'نتيجة منشورة';
    if (item['status'] == 'completed') return 'تم الفحص بانتظار النشر';
    return _statusLabel(item['status']);
  }

  Widget reportCard(Map version, {required bool latest}) => AccountCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountBadge(
          latest
              ? (version['version'] == 1 ? 'النسخة المعتمدة' : 'النسخة المصححة')
              : 'نسخة سابقة',
          warning: !latest,
        ),
        Text(
          '${version['title']}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        AccountValue('الإصدار', '${version['version']}'),
        AccountValue('تاريخ النشر', accountDate(version['published_at'])),
        if (version['reason'] != null)
          AccountValue('سبب التصحيح', '${version['reason']}'),
        if (version['reviewed_at'] != null) ...[
          AccountValue('راجعه الطبيب', accountDate(version['reviewed_at'])),
          AccountValue('ملاحظة الطبيب', '${version['review_note']}'),
        ] else if (latest)
          AccountNote(
            record['doctor_diagnostic_order_id'] == null
                ? 'لم تُسجّل مراجعة طبيب لهذا الإصدار.'
                : 'بانتظار مراجعة الطبيب',
          ),
        if (!latest) const AccountNote('هذه نسخة سابقة. راجع الإصدار الأحدث.'),
        AccountButton(
          label: latest ? 'تنزيل النسخة المعتمدة' : 'تنزيل النسخة السابقة',
          secondary: !latest,
          onPressed: busy
              ? null
              : () => downloadResult(version['version'] as int),
        ),
      ],
    ),
  );

  Future<void> downloadResult([int? version]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final path = Uri(
        path: '${_requestsPath(widget.patient)}/${record['id']}/result',
        queryParameters: {
          if (version != null) 'version': '$version',
          if (kIsWeb) 'format': 'base64',
        },
      ).toString();
      // Fetch the authenticated PDF as data before handing the file to the browser.
      final bytes = kIsWeb
          ? base64Decode(
              (await widget.api.request('GET', path))['data']['pdf_base64']
                  as String,
            )
          : await widget.api.download(path);
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName:
            'THERA-${record['reference']}${version == null ? '' : '-v$version'}.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: widget.versionsOnly ? 'إصدارات التقرير' : 'متابعة طلب الفحص',
    busy: busy,
    error: error,
    onRetry: refresh,
    onRefresh: refresh,
    children: [
      BookingIdentity(patient: widget.patient),
      if (available && widget.versionsOnly) ...[
        AccountValue('مرجع الطلب', '${record['reference']}'),
        for (final version in record['result']?['versions'] as List? ?? [])
          reportCard(
            version as Map,
            latest: version['version'] == record['result']['version'],
          ),
      ] else if (available) ...[
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${record['reference']}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AccountBadge(
                  itemStatus({
                    ...record,
                    'version': record['result']?['version'],
                    'reviewed':
                        record['result']?['versions']?.first?['reviewed_at'] !=
                        null,
                  }).tr(context),
                  warning: record['status'] == 'needs_information',
                ),
              ),
              AccountValue('الجهة', '${record['department']['name']}'),
              AccountValue('الفحص', '${record['examination_name']}'),
            ],
          ),
        ),
        if (record['items'] case final List items) ...[
          Text(
            'الفحوصات في هذا الطلب'.tr(context),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final item in items)
            AccountLink(
              title: '${item['name']}',
              icon: 'file-text',
              subtitle:
                  "${item['provider']} · ${itemStatus(item as Map).tr(context)}",
              onTap: busy
                  ? null
                  : () => item['id'] == record['id']
                        ? showDialog<void>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: Text('حالة الفحص'.tr(context)),
                              content: Text(
                                "${item['name']} · ${record['reference']} · ${itemStatus(item).tr(context)}",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: Text('رجوع'.tr(context)),
                                ),
                              ],
                            ),
                          )
                        : openRequest(item['id'] as int),
            ),
        ],
        if (record['original_request_id'] case final int original)
          AccountButton(
            label: 'العودة للطلب الأصلي',
            secondary: true,
            onPressed: busy ? null : () => openRequest(original),
          ),
        if (record['replacement_id'] case final int replacement)
          AccountLink(
            title: 'الطلب البديل',
            icon: 'file-text',
            subtitle: _statusLabel(record['replacement_status']).tr(context),
            onTap: busy ? null : () => openRequest(replacement),
          )
        else if (record['status'] == 'rejected') ...[
          if ((record['alternatives'] as List? ?? []).isEmpty)
            const AccountNote('لا توجد جهة بديلة متاحة لنفس الفحص حاليًا.'),
          for (final option in record['alternatives'] as List? ?? [])
            AccountLink(
              title: 'جهة بديلة للفحص',
              icon: 'file-text',
              subtitle: '${option['department']['name']}',
              onTap: busy ? null : () => alternate(option as Map),
            ),
        ],
        if (record['doctor_diagnostic_order_id'] case final int order)
          AccountButton(
            label: 'طلب الفحص الأصلي',
            secondary: true,
            onPressed: busy
                ? null
                : () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PatientRecordsPage(
                        api: widget.api,
                        patient: widget.patient,
                        document: (type: 'order', id: order),
                      ),
                    ),
                  ),
          ),
        if (record['response_note'] case final String note when note.isNotEmpty)
          AccountCard(child: Text(note)),
        if (record['appointment'] case final Map appointment) ...[
          AccountCard(
            child: ((appointment['options'] as List?)?.length ?? 0) > 1
                ? const AccountValue(
                    'المواعيد المقترحة',
                    'بانتظار اختيار الموعد',
                  )
                : AccountValue(
                    appointment['confirmed_at'] == null
                        ? 'الموعد المقترح'
                        : 'الموعد المؤكد',
                    _appointmentDate(context, appointment),
                  ),
          ),
          AccountButton(
            key: const ValueKey('diagnostic_appointment'),
            label: 'موعد الفحص والتحضير',
            secondary: true,
            onPressed: busy ? null : openAppointment,
          ),
        ] else if (record['status'] == 'accepted')
          const AccountNote('بانتظار عرض الموعد من القسم.'),
        if (record['result']?['versions'] case final List versions
            when versions.isNotEmpty) ...[
          reportCard(versions.first as Map, latest: true),
          AccountButton(
            label: 'إصدارات التقرير',
            secondary: true,
            onPressed: busy
                ? null
                : () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DiagnosticTrackingPage(
                        api: widget.api,
                        patient: widget.patient,
                        initial: record,
                        versionsOnly: true,
                      ),
                    ),
                  ),
          ),
        ] else if (record['result'] case final Map result)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'نتيجة الفحص المنشورة'.tr(context),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AccountValue('النتيجة', '${result['title']}'),
                AccountValue(
                  'تاريخ النشر',
                  accountDate(result['published_at']),
                ),
                const SizedBox(height: 12),
                AccountButton(
                  key: const ValueKey('diagnostic_download_result'),
                  label: 'تنزيل النتيجة (PDF)',
                  icon: 'file-text',
                  onPressed: busy ? null : downloadResult,
                ),
              ],
            ),
          )
        else if (record['status'] == 'completed')
          const AccountNote('النتيجة بانتظار النشر من القسم.'),
        if (record['status'] == 'needs_information')
          AccountButton(
            key: const ValueKey('diagnostic_complete'),
            label: 'استكمال البيانات المطلوبة',
            onPressed: busy ? null : complete,
          ),
      ],
      AccountButton(
        key: const ValueKey('diagnostic_refresh'),
        label: 'تحديث حالة الطلب',
        secondary: true,
        onPressed: busy ? null : refresh,
      ),
    ],
  );
}

String _appointmentDate(BuildContext context, Map appointment) {
  final label = _appointmentDay(context, appointment['date']);
  return '$label · ${appointment['time']}';
}

String _appointmentDay(BuildContext context, Object? value) {
  final date = DateTime.tryParse('$value');
  return date == null
      ? ''
      : MaterialLocalizations.of(context).formatMediumDate(date);
}

class _DiagnosticAppointmentPage extends StatefulWidget {
  const _DiagnosticAppointmentPage({
    required this.api,
    required this.patient,
    required this.initial,
  });

  final PatientApi api;
  final Map<String, dynamic> patient, initial;

  @override
  State<_DiagnosticAppointmentPage> createState() =>
      _DiagnosticAppointmentPageState();
}

class _DiagnosticAppointmentPageState
    extends State<_DiagnosticAppointmentPage> {
  late Map<String, dynamic> record = widget.initial;
  String? selectedStartsAt;
  bool busy = false;
  String? error;

  String get requestPath => '${_requestsPath(widget.patient)}/${record['id']}';

  Future<void> refresh() =>
      updateAppointment(() => widget.api.request('GET', requestPath));

  Future<void> confirm() => updateAppointment(
    () => widget.api.request('POST', '$requestPath/confirm-appointment', {
      'revision': record['revision'],
      if (selectedStartsAt != null) 'starts_at': selectedStartsAt,
    }),
  );

  Future<void> updateAppointment(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await request();
      if (mounted) {
        setState(() {
          record = Map<String, dynamic>.from(response['data'] as Map);
          selectedStartsAt = null;
        });
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appointment = record['appointment'] as Map?;
    final confirmed = appointment?['confirmed_at'] != null;
    final canConfirm = appointment?['can_confirm'] == true;
    final options = appointment?['options'] as List?;
    final optionsByDay = <String, List<Map>>{};
    for (final option in options?.whereType<Map>() ?? const <Map>[]) {
      optionsByDay.putIfAbsent('${option['date']}', () => []).add(option);
    }
    final price = appointment?['price'];
    return TheraAccountPage(
      title: 'موعد الفحص والتحضير',
      busy: busy,
      error: error,
      onRetry: refresh,
      onRefresh: refresh,
      children: [
        BookingIdentity(patient: widget.patient),
        if (appointment == null)
          const AccountNote('الموعد غير متاح حاليًا.')
        else ...[
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${record['department']['name']}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      AccountBadge(
                        confirmed
                            ? 'موعد مؤكد'
                            : canConfirm
                            ? 'بانتظار اختيار الموعد'
                            : 'انتهت مدة التأكيد',
                        warning: !confirmed,
                      ),
                    ],
                  ),
                ),
                AccountValue(
                  'الخدمة المقبولة',
                  '${record['examination_name']}',
                ),
                if (!canConfirm || options == null)
                  AccountValue('الموعد', _appointmentDate(context, appointment))
                else if (optionsByDay.length == 1)
                  AccountValue(
                    'تاريخ الموعد',
                    _appointmentDay(context, optionsByDay.keys.single),
                  ),
                if (price is Map &&
                    price['amount_minor'] is num &&
                    price['currency'] is String)
                  AccountValue(
                    'السعر المؤكد',
                    bookingMoney(
                      price['amount_minor'],
                      price['currency'] as String,
                    ),
                  ),
                const AccountValue('التوقيت', 'توقيت الخليل'),
              ],
            ),
          ),
          if (appointment['preparation'] case final String preparation
              when preparation.trim().isNotEmpty)
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'التحضير قبل الفحص'.tr(context),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(preparation),
                ],
              ),
            ),
          if (canConfirm && options != null) ...[
            Text(
              'اختر وقتًا متاحًا'.tr(context),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final day in optionsByDay.entries) ...[
              if (optionsByDay.length > 1)
                Text(_appointmentDay(context, day.key)),
              Row(
                spacing: 8,
                children: [
                  for (final option in day.value)
                    Expanded(
                      child: ChoiceChip(
                        key: ValueKey('diagnostic_slot_${option['starts_at']}'),
                        label: Center(child: Text('${option['time']}')),
                        labelPadding: EdgeInsets.zero,
                        selected: selectedStartsAt == option['starts_at'],
                        showCheckmark: false,
                        backgroundColor: Colors.white,
                        selectedColor: const Color(0xffe8eeff),
                        side: BorderSide(
                          color: selectedStartsAt == option['starts_at']
                              ? accountBlue
                              : accountLine,
                        ),
                        onSelected: busy
                            ? null
                            : (_) => setState(
                                () => selectedStartsAt =
                                    option['starts_at'] as String,
                              ),
                      ),
                    ),
                ],
              ),
            ],
          ],
          if (canConfirm)
            AccountButton(
              key: const ValueKey('diagnostic_confirm_appointment'),
              label: 'تأكيد الموعد',
              onPressed: busy || (options != null && selectedStartsAt == null)
                  ? null
                  : confirm,
            ),
        ],
      ],
    );
  }
}
