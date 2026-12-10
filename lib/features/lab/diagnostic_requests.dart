import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../patient_account/booking_widgets.dart';
import '../patient_account/bookings.dart';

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
    required this.recordKind,
    required this.acceptsInternalOrders,
  });

  final PatientApi api;
  final Map<String, dynamic> patient, department, exam;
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
              recordKind: recordKind,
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
    this.acceptsInternalOrders = false,
    this.existing,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final Map<String, dynamic>? department, exam, existing;
  final String? recordKind;
  final bool acceptsInternalOrders;

  @override
  State<_DiagnosticRequestForm> createState() => _DiagnosticRequestFormState();
}

class _DiagnosticRequestFormState extends State<_DiagnosticRequestForm> {
  final formKey = GlobalKey<FormState>();
  final notes = TextEditingController();
  final requestKey = bookingRequestKey();
  late String source = widget.exam?['requires_order'] == true
      ? (widget.acceptsInternalOrders ? 'internal' : 'external')
      : 'direct';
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
      if (mounted) setState(() => orders = available);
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
              fields.map((key, value) => MapEntry(key, '$value')),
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
            builder: (_) => _DiagnosticTrackingPage(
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
                  setState(() => source = value);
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
            onChanged: busy || loadingOrders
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
        builder: (_) => _DiagnosticTrackingPage(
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

class _DiagnosticTrackingPage extends StatefulWidget {
  const _DiagnosticTrackingPage({
    required this.api,
    required this.patient,
    required this.initial,
  });

  final PatientApi api;
  final Map<String, dynamic> patient, initial;

  @override
  State<_DiagnosticTrackingPage> createState() =>
      _DiagnosticTrackingPageState();
}

class _DiagnosticTrackingPageState extends State<_DiagnosticTrackingPage> {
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

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'متابعة طلب الفحص',
    busy: busy,
    error: error,
    onRetry: refresh,
    onRefresh: refresh,
    children: [
      BookingIdentity(patient: widget.patient),
      if (available) ...[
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
                  _statusLabel(record['status']).tr(context),
                  warning: record['status'] == 'needs_information',
                ),
              ),
              AccountValue('الجهة', '${record['department']['name']}'),
              AccountValue('الفحص', '${record['examination_name']}'),
            ],
          ),
        ),
        if (record['response_note'] case final String note when note.isNotEmpty)
          AccountCard(child: Text(note)),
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
