import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../patient_account/booking_widgets.dart';
import '../patient_account/bookings.dart';
import '../patient_account/records.dart';

String _requests(Map patient) =>
    'patients/${patient['public_id']}/pharmacy-requests';

String _status(Object? value) => switch (value) {
  'quoted' => 'بانتظار موافقتك',
  'ready' => 'جاهز للصرف',
  'partial' => 'مصروف جزئيًا',
  'dispensed' => 'مصروف بالكامل',
  'declined' => 'العرض غير مقبول',
  'unavailable' => 'تعذر الصرف',
  _ => 'قيد المراجعة',
};

class PatientPharmacyPage extends StatefulWidget {
  const PatientPharmacyPage({
    super.key,
    required this.api,
    required this.patient,
    this.tracking = false,
    this.prescriptionId,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final bool tracking;
  final int? prescriptionId;

  @override
  State<PatientPharmacyPage> createState() => _PatientPharmacyPageState();
}

class _PatientPharmacyPageState extends State<PatientPharmacyPage> {
  List<dynamic> rows = [];
  bool busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request(
        'GET',
        widget.tracking ? _requests(widget.patient) : 'pharmacies',
      );
      if (mounted) setState(() => rows = result['data'] as List);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(Widget page) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => page));
    if (widget.tracking && mounted) await refresh();
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: widget.tracking ? 'طلبات الصيدلية' : 'الصيدليات',
    busy: busy,
    error: error,
    onRetry: refresh,
    onRefresh: refresh,
    children: [
      BookingIdentity(patient: widget.patient),
      if (!widget.tracking)
        AccountButton(
          label: 'طلبات الصيدلية',
          secondary: true,
          onPressed: busy
              ? null
              : () => open(
                  PatientPharmacyPage(
                    api: widget.api,
                    patient: widget.patient,
                    tracking: true,
                  ),
                ),
        ),
      if (!busy && error == null && rows.isEmpty)
        AccountNote(
          widget.tracking
              ? 'ما في طلبات صيدلية حاليًا.'
              : 'لا توجد صيدليات متاحة حاليًا.',
        ),
      for (final row in rows)
        AccountCard(
          child: widget.tracking
              ? ListTile(
                  key: ValueKey('pharmacy_request_${row['id']}'),
                  title: Text(
                    '${row['reference']} · ${row['department']['name']}',
                  ),
                  subtitle: Text(_status(row['status']).tr(context)),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: busy
                      ? null
                      : () => open(
                          PharmacyStatusPage(
                            api: widget.api,
                            patient: widget.patient,
                            initial: row as Map,
                          ),
                        ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (row['photo_url'] case final String url
                        when url.isNotEmpty)
                      Image.network(
                        url,
                        height: 144,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.medication_outlined),
                      )
                    else
                      const Icon(
                        Icons.medication_outlined,
                        size: 48,
                        color: accountBlue,
                      ),
                    ListTile(
                      title: Text('${row['name']}'),
                      subtitle: Text('${row['city'] ?? ''}'),
                    ),
                    AccountButton(
                      key: ValueKey('pharmacy_profile_${row['id']}'),
                      label: 'عرض الصيدلية',
                      secondary: true,
                      onPressed: busy
                          ? null
                          : () => open(
                              _PharmacyProfile(
                                api: widget.api,
                                patient: widget.patient,
                                pharmacy: row as Map,
                                prescriptionId: widget.prescriptionId,
                              ),
                            ),
                    ),
                  ],
                ),
        ),
    ],
  );
}

class _PharmacyProfile extends StatelessWidget {
  const _PharmacyProfile({
    required this.api,
    required this.patient,
    required this.pharmacy,
    required this.prescriptionId,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final Map pharmacy;
  final int? prescriptionId;

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'ملف الصيدلية',
    children: [
      BookingIdentity(patient: patient),
      AccountCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${pharmacy['name']}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (pharmacy['address'] case final String address
                when address.isNotEmpty)
              AccountValue('العنوان', address),
            if (pharmacy['phone'] case final String phone when phone.isNotEmpty)
              AccountValue('هاتف الاستقبال', phone),
          ],
        ),
      ),
      AccountButton(
        key: const ValueKey('pharmacy_send_prescription'),
        label: 'إرسال وصفة',
        icon: 'file-text',
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => _PharmacySendPage(
              api: api,
              patient: patient,
              pharmacy: pharmacy,
              prescriptionId: prescriptionId,
            ),
          ),
        ),
      ),
      const AccountNote('تؤكد الصيدلية التوفر والسعر والكمية بعد مراجعة طلبك.'),
      AccountButton(
        label: 'طلبات الصيدلية',
        secondary: true,
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                PatientPharmacyPage(api: api, patient: patient, tracking: true),
          ),
        ),
      ),
    ],
  );
}

class _PharmacySendPage extends StatefulWidget {
  const _PharmacySendPage({
    required this.api,
    required this.patient,
    required this.pharmacy,
    required this.prescriptionId,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final Map pharmacy;
  final int? prescriptionId;

  @override
  State<_PharmacySendPage> createState() => _PharmacySendPageState();
}

class _PharmacySendPageState extends State<_PharmacySendPage> {
  List<dynamic> prescriptions = [];
  late String source = widget.pharmacy['accepts_internal_orders'] == true
      ? 'internal'
      : 'external';
  Object? selected;
  Uint8List? proof;
  String? filename;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (source == 'internal') load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await widget.api.request(
        'GET',
        'patients/${widget.patient['public_id']}/pharmacy-prescriptions',
      );
      if (mounted) {
        setState(() {
          prescriptions = response['data'] as List;
          selected = widget.prescriptionId == null
              ? (prescriptions.isEmpty ? null : prescriptions.first['id'])
              : prescriptions.any((row) => row['id'] == widget.prescriptionId)
              ? widget.prescriptionId
              : null;
        });
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (!mounted || picked == null) return;
      final size = await picked.length();
      final bytes = size != null && size > 0 && size <= 5 * 1024 * 1024
          ? await picked.readAsBytes()
          : null;
      if (!mounted) return;
      setState(() {
        proof = bytes;
        filename = bytes == null ? null : picked.name;
        error = proof == null ? 'حجم المرفق يجب ألا يتجاوز 5 ميغابايت.' : null;
      });
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    }
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final path = _requests(widget.patient);
      final result = source == 'internal'
          ? await widget.api.request('POST', path, {
              'department_id': widget.pharmacy['id'],
              'source': source,
              'prescription_id': selected,
            })
          : await widget.api.upload(
              path,
              {'department_id': '${widget.pharmacy['id']}', 'source': source},
              filename!,
              proof!,
            );
      if (!mounted) return;
      setState(() => busy = false);
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (_) => PharmacyStatusPage(
            api: widget.api,
            patient: widget.patient,
            initial: result['data'] as Map,
          ),
        ),
      );
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception.toString();
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'إرسال وصفة',
    busy: busy,
    error: error,
    onRetry: source == 'internal' && prescriptions.isEmpty ? load : null,
    children: [
      BookingIdentity(patient: widget.patient),
      DropdownButtonFormField<String>(
        key: const ValueKey('pharmacy_source'),
        initialValue: source,
        decoration: InputDecoration(labelText: 'مصدر الوصفة'.tr(context)),
        items: [
          if (widget.pharmacy['accepts_internal_orders'] == true)
            DropdownMenuItem(
              value: 'internal',
              child: Text('وصفة THERA معتمدة'.tr(context)),
            ),
          DropdownMenuItem(
            value: 'external',
            child: Text('وصفة خارجية مرفقة'.tr(context)),
          ),
        ],
        onChanged: busy ? null : (value) => setState(() => source = value!),
      ),
      if (source == 'internal') ...[
        if (widget.prescriptionId != null && selected == null)
          const AccountNote('الوصفة المحددة غير متاحة للصرف.'),
        if (prescriptions.isNotEmpty)
          DropdownButtonFormField<Object>(
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'الوصفة المعتمدة'.tr(context),
            ),
            items: prescriptions
                .map(
                  (row) => DropdownMenuItem<Object>(
                    value: row['id'] as Object,
                    child: Text(
                      "RX-${row['id']} · ${row['doctor']} · ${row['date']}",
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: busy
                ? null
                : (value) => setState(() => selected = value),
          )
        else if (!busy)
          const AccountNote('ما في وصفات ثيرا معتمدة لهذا المستفيد.'),
      ] else ...[
        AccountButton(
          key: const ValueKey('pharmacy_attachment'),
          label: 'إرفاق وصفة خارجية',
          secondary: true,
          onPressed: busy ? null : pick,
        ),
        if (filename != null) Text(filename!),
        const AccountNote(
          'المرفق يحتاج مراجعة الصيدلية ولا يصبح وصفة ثيرا معتمدة. PDF أو JPG أو PNG.',
        ),
      ],
      AccountButton(
        key: const ValueKey('pharmacy_submit'),
        label: 'إرسال للمراجعة',
        onPressed:
            busy || (source == 'internal' ? selected == null : proof == null)
            ? null
            : submit,
      ),
    ],
  );
}

class PharmacyStatusPage extends StatefulWidget {
  const PharmacyStatusPage({
    super.key,
    required this.api,
    required this.patient,
    required this.initial,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  final Map initial;

  @override
  State<PharmacyStatusPage> createState() => _PharmacyStatusPageState();
}

class _PharmacyStatusPageState extends State<PharmacyStatusPage> {
  late Map record = widget.initial;
  bool busy = false;
  bool reviewing = false;
  final selected = <int>{};
  bool get accepts => selected.isNotEmpty;

  Future<void> choosePharmacy() async {
    setState(() => busy = true);
    int? target;
    try {
      final response = await widget.api.request('GET', 'pharmacies');
      if (!mounted) return;
      final options = (response['data'] as List).where(
        (p) =>
            record['source'] != 'internal' ||
            p['accepts_internal_orders'] == true,
      );
      target = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('طلب مراجعة جديدة'),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('اختاري الصيدلية لمراجعة الكميات المتبقية فقط.'),
            ),
            for (final p in options)
              SimpleDialogOption(
                child: Text(p['name'].toString()),
                onPressed: () => Navigator.pop(context, p['id']),
              ),
            SimpleDialogOption(
              child: const Text('إلغاء'),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
      if (!mounted || target == null) return;
      final name = options.firstWhere((p) => p['id'] == target)['name'];
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('إرسال إلى $name؟'),
          content: const Text(
            'ستتم مشاركة الوصفة والكميات المصروفة والمتبقية مع الصيدلية المختارة. ستتولى وحدها متابعة الطلب بعد الإرسال.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأكيد الإرسال'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
      return;
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) await update(decision: 'resubmit', department: target);
  }

  String? error;

  Future<void> update({String? decision, int? department}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final path = '${_requests(widget.patient)}/${record['id']}';
    try {
      final result = decision == null
          ? await widget.api.request('GET', path)
          : await widget.api.request('POST', '$path/decision', {
              'revision': record['revision'],
              'decision': decision,
              'accept_alternatives': accepts,
              'alternative_indices': selected.toList(),
              if (department != null) 'department_id': department,
            });
      if (mounted) {
        setState(() {
          record = result['data'] as Map;
          reviewing = false;
          selected.clear();
        });
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget itemCard(
    BuildContext context,
    Map item,
    Map? offer,
    String? currency,
    bool ready,
    bool hasDispensing,
    int index,
  ) {
    final alternative = offer?['alternative'] as Map?;
    return AccountCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${item['name']}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          AccountValue(
            'المطلوب',
            '${item['requested'] ?? item['prescription_quantity'] ?? ''}',
          ),
          if (offer != null)
            AccountValue(
              'المتوفر حسب العرض',
              '${ready ? offer['approved'] : offer['available']}',
            ),
          if (hasDispensing) ...[
            AccountValue('المصروف فعليًا', '${item['dispensed']}'),
            AccountValue(
              'المتبقي',
              '${(item['requested'] as int) - (item['dispensed'] as int)}',
            ),
          ],
          if (alternative != null) ...[
            const AccountBadge('بديل مقترح', warning: true),
            if (reviewing || ready) ...[
              AccountValue(
                'البديل من الصيدلية',
                '${alternative['alternative']} · ${alternative['strength']} · ${alternative['form']}',
              ),
              AccountValue('سبب الاقتراح', '${alternative['reason']}'),
              AccountValue(
                'سعر وحدة البديل',
                bookingMoney(offer!['unit_minor'], currency!),
              ),
              if (!ready)
                CheckboxListTile(
                  value: selected.contains(index),
                  title: const Text('أوافق على هذا البديل'),
                  onChanged: busy
                      ? null
                      : (value) => setState(() {
                          if (value == true) {
                            selected.add(index);
                          } else {
                            selected.remove(index);
                          }
                        }),
                ),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = record['status'];
    final quote = record['quote'] as Map?;
    final offers = (quote?['lines'] as List?) ?? const [];
    final items = (record['items'] as List?) ?? const [];
    final dispensings = (record['dispensings'] as List?) ?? const [];
    final showingQuote = status == 'quoted' || status == 'ready';
    final hasAlternatives = offers.any((line) => line['alternative'] != null);
    final amount = status == 'ready'
        ? offers.fold<int>(
            0,
            (sum, line) =>
                sum + (line['approved'] as int) * (line['unit_minor'] as int),
          )
        : status == 'quoted' && hasAlternatives
        ? offers.indexed.fold<int>(
            0,
            (sum, entry) =>
                sum +
                ((entry.$2['alternative'] == null ||
                        selected.contains(entry.$1))
                    ? (entry.$2['available'] as int) *
                          (entry.$2['unit_minor'] as int)
                    : 0),
          )
        : quote?['total_minor'];

    return TheraAccountPage(
      title: reviewing
          ? 'مراجعة البديل'
          : showingQuote
          ? 'عرض الصيدلية'
          : dispensings.isNotEmpty
          ? 'تفاصيل الصرف'
          : 'متابعة مراجعة الصيدلية',
      busy: busy,
      error: error,
      onRetry: update,
      onRefresh: update,
      onBack: reviewing
          ? () => setState(() {
              reviewing = false;
              selected.clear();
            })
          : null,
      children: [
        BookingIdentity(patient: widget.patient),
        if (status == 'review')
          const AccountNote(
            'تراجع الصيدلية الوصفة والتوفر والكمية قبل إرسال العرض.',
          ),
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AccountBadge(
                  _status(status),
                  warning: status != 'dispensed' && status != 'ready',
                ),
              ),
              AccountValue('مرجع الطلب', '${record['reference']}'),
              AccountValue('الصيدلية', '${record['department']['name']}'),
              if (showingQuote && amount != null)
                AccountValue(
                  hasAlternatives
                      ? 'إجمالي الأصناف المختارة'
                      : 'السعر للعناصر المتاحة',
                  bookingMoney(amount, quote!['currency'] as String),
                ),
            ],
          ),
        ),
        if (record['review_note'] case final String note when note.isNotEmpty)
          AccountCard(child: Text(note)),
        for (final (index, item) in items.indexed)
          itemCard(
            context,
            item as Map,
            showingQuote && index < offers.length ? offers[index] as Map : null,
            quote?['currency'] as String?,
            status == 'ready',
            dispensings.isNotEmpty,
            index,
          ),
        for (final batch in dispensings)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (batch['department_name'] != null)
                  AccountValue(
                    'جهة الصرف',
                    batch['department_name'].toString(),
                  ),
                if (batch['total_minor'] != null && batch['currency'] != null)
                  AccountValue(
                    'قيمة الدفعة',
                    bookingMoney(batch['total_minor'], batch['currency']),
                  ),
                AccountValue('تاريخ الصرف', accountDate(batch['at'])),
                for (final line in batch['lines'] as List)
                  AccountValue(
                    line['alternative'] == null
                        ? '${line['name']}'
                        : '${line['name']} ← ${line['alternative']['alternative']}',
                    '${line['quantity']}',
                  ),
              ],
            ),
          ),
        if (status == 'quoted') ...[
          if (hasAlternatives && !reviewing)
            AccountButton(
              key: const ValueKey('pharmacy_review_alternative'),
              label: 'مراجعة البديل',
              secondary: true,
              onPressed: busy ? null : () => setState(() => reviewing = true),
            ),

          AccountButton(
            key: const ValueKey('pharmacy_approve_quote'),
            label: hasAlternatives && !accepts
                ? 'تأكيد الأصناف الأصلية فقط'
                : accepts
                ? 'تأكيد الأصناف المختارة'
                : 'تأكيد الأصناف المتاحة',
            onPressed:
                busy ||
                    !offers.indexed.any(
                      (entry) =>
                          entry.$2['available'] > 0 &&
                          (entry.$2['alternative'] == null ||
                              selected.contains(entry.$1)),
                    )
                ? null
                : () => update(decision: 'accept'),
          ),
          AccountButton(
            label: 'رفض العرض',
            secondary: true,
            onPressed: busy ? null : () => update(decision: 'reject'),
          ),
        ],
        if (const ['partial', 'unavailable', 'declined'].contains(status))
          AccountButton(
            label: dispensings.isEmpty
                ? 'إعادة الطلب أو اختيار صيدلية أخرى'
                : 'طلب المتبقي من صيدلية',
            onPressed: busy ? null : choosePharmacy,
          ),
        if (record['doctor_prescription_id'] != null)
          AccountButton(
            label: 'الوصفة الأصلية',
            secondary: true,
            onPressed: busy
                ? null
                : () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PatientRecordsPage(
                        document: (
                          type: 'prescription',
                          id: record['doctor_prescription_id'] as int,
                        ),
                        api: widget.api,
                        patient: widget.patient,
                      ),
                    ),
                  ),
          ),
        AccountButton(
          key: const ValueKey('pharmacy_refresh'),
          label: 'تحديث حالة الطلب',
          secondary: true,
          onPressed: busy ? null : update,
        ),
      ],
    );
  }
}
