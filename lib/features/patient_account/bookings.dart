import '../../core/localization/patient_strings.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_design_icon.dart';
import '../../core/shared_widgets/thera_appointment_tile.dart';
import 'booking_flow.dart';
import 'qr_scan.dart';
import 'booking_widgets.dart';
import 'appointment_actions.dart';
import 'records.dart';
import 'refunds.dart';

String bookingMoney(dynamic amount, String currency) {
  final decimals = currency == 'JOD' ? 3 : 2;
  return '${((amount as num) / pow(10, decimals)).toStringAsFixed(decimals)} $currency';
}

String bookingState(dynamic state) =>
    const {
      'pending_payment': 'بانتظار الدفع',
      'confirmed': 'مؤكد',
      'expired': 'انتهت مهلة الدفع',
      'cancelled': 'ملغى',
      'completed': 'مكتمل',
      'no_show': 'لم يحضر',
      'unpaid': 'غير مدفوع',
      'partial': 'مدفوع جزئيًا',
      'paid': 'مدفوع',
      'not_arrived': 'لم يصل',
      'waiting_payment': 'ينتظر التحصيل',
      'ready': 'جاهز وينتظر',
      'called': 'تم استدعاؤك',
      'in_visit': 'داخل الزيارة',
      'closed': 'مغلق',
    }[state] ??
    state.toString();

String bookingDisplayState(Map appointment) =>
    appointment['status'] == 'pending_payment' &&
        appointment['bank_transfer']?['status'] == 'pending'
    ? 'الحوالة قيد المراجعة'
    : bookingState(appointment['status']);

String bookingRequestKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class PatientBookingsPage extends StatefulWidget {
  const PatientBookingsPage({
    super.key,
    required this.api,
    required this.patient,
    this.initialTab = 0,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  final int initialTab;
  @override
  State<PatientBookingsPage> createState() => _PatientBookingsPageState();
}

class _PatientBookingsPageState extends State<PatientBookingsPage> {
  List<dynamic> appointments = [];
  List<Map<String, dynamic>> profiles = [];
  late Map<String, dynamic> patient = Map.of(widget.patient);
  bool busy = false;
  String? error;
  bool showPast = false;
  String get path => 'patients/${patient['public_id']}/appointments';
  @override
  void initState() {
    super.initState();
    if (widget.initialTab != 0) reload(loadProfiles: true);
  }

  Future<void> reload({bool loadProfiles = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (loadProfiles || profiles.isEmpty) {
        final result = await widget.api.request('GET', 'patients');
        if (!mounted) return;
        final available = (result['data'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        if (available.isNotEmpty &&
            !available.any((row) => row['public_id'] == patient['public_id'])) {
          setState(() {
            profiles = available;
            patient = available.first;
            appointments = [];
          });
          throw Exception(
            'لم يعد المستفيد السابق متاحًا. اختر المستفيد وحاول مجددًا.'.tr(
              context,
            ),
          );
        }
        setState(() => profiles = available.isEmpty ? [patient] : available);
      }
      final rows = <dynamic>[];
      var page = 1, lastPage = 1;
      do {
        final result = await widget.api.request('GET', '$path?page=$page');
        if (!mounted) return;
        rows.addAll(result['data'] as List);
        lastPage = (result['meta']?['last_page'] as num?)?.toInt() ?? 1;
        page++;
      } while (page <= lastPage);
      if (mounted) setState(() => appointments = rows);
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> details(Map<String, dynamic> appointment) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AppointmentPage(
          api: widget.api,
          patient: Map.of(patient),
          initial: appointment,
        ),
      ),
    );
    if (mounted) await reload();
  }

  bool upcoming(Map row) {
    if (!['confirmed', 'pending_payment'].contains(row['status'])) {
      return false;
    }
    final start = DateTime.tryParse(row['starts_at']?.toString() ?? '');
    if (start == null) return false;
    final end = DateTime.tryParse(row['ends_at']?.toString() ?? '');
    final duration = (row['duration_minutes'] as num?)?.toInt() ?? 30;
    return (end ?? start.add(Duration(minutes: duration))).isAfter(
      DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialTab == 0) {
      return PatientBookingFlowPage(api: widget.api, patient: patient);
    }
    final visible =
        appointments.where((row) => upcoming(row as Map) != showPast).toList()
          ..sort(
            (a, b) => showPast
                ? b['starts_at'].toString().compareTo(a['starts_at'].toString())
                : a['starts_at'].toString().compareTo(
                    b['starts_at'].toString(),
                  ),
          );
    final options = profiles.isEmpty ? [patient] : profiles;
    return TheraAccountPage(
      title: 'مواعيدي',
      busy: busy,
      error: error,
      onRetry: reload,
      onRefresh: reload,
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: accountLine),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              const TheraDesignIcon('users-round', size: 17),
              const SizedBox(width: 9),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const ValueKey('appointments_patient'),
                    isDense: true,
                    value: patient['public_id'] as String,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 12,
                      color: accountInk,
                      height: 1.6,
                    ),
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: accountBlue,
                    ),
                    items: options
                        .map(
                          (profile) => DropdownMenuItem<String>(
                            value: profile['public_id'] as String,
                            child: Text('${profile['name']}'),
                          ),
                        )
                        .toList(),
                    selectedItemBuilder: (context) => options
                        .map(
                          (profile) => Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${'المستفيد'.tr(context)}: ',
                                    style: const TextStyle(
                                      color: accountMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  TextSpan(text: '${profile['name']}'),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: busy
                        ? null
                        : (id) {
                            if (id == null || id == patient['public_id']) {
                              return;
                            }
                            setState(() {
                              patient = Map.of(
                                options.firstWhere(
                                  (profile) => profile['public_id'] == id,
                                ),
                              );
                              appointments = [];
                              showPast = false;
                            });
                            reload();
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            for (final past in [false, true]) ...[
              TextButton(
                key: ValueKey(
                  past ? 'appointments_past' : 'appointments_upcoming',
                ),
                onPressed: busy ? null : () => setState(() => showPast = past),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: showPast == past
                      ? const Color(0xffeaf0fe)
                      : Colors.white,
                  foregroundColor: showPast == past
                      ? accountBlue
                      : accountMuted,
                  side: BorderSide(
                    color: showPast == past ? accountBlue : accountLine,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Almarai',
                    fontSize: 11,
                    height: 1.6,
                  ),
                ),
                child: Text((past ? 'السابقة' : 'القادمة').tr(context)),
              ),
              if (!past) const SizedBox(width: 5),
            ],
          ],
        ),
        if (!busy && visible.isEmpty && error == null)
          const AccountNote('ما فيه مواعيد بهالقائمة.'),
        for (final row in visible)
          TheraAppointmentTile(
            key: ValueKey('appointment_${row['id']}'),
            appointment: Map<String, dynamic>.from(row as Map),
            statusLabel: bookingDisplayState(row).tr(context),
            onTap: busy ? null : () => details(Map<String, dynamic>.from(row)),
          ),
        OutlinedButton(
          key: const ValueKey('appointments_new'),
          onPressed: busy
              ? null
              : () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PatientBookingFlowPage(
                        api: widget.api,
                        patient: Map.of(patient),
                      ),
                    ),
                  );
                  if (mounted) reload();
                },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 49),
            backgroundColor: Colors.white,
            side: const BorderSide(color: accountLine),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, size: 20),
              const SizedBox(width: 8),
              Text(
                'حجز موعد جديد'.tr(context),
                style: const TextStyle(
                  fontFamily: 'Almarai',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AppointmentPage extends StatefulWidget {
  const AppointmentPage({
    super.key,
    required this.api,
    required this.patient,
    required this.initial,
  });
  final PatientApi api;
  final Map<String, dynamic> patient, initial;
  @override
  State<AppointmentPage> createState() => _AppointmentPageState();
}

class _AppointmentPageState extends State<AppointmentPage> {
  late Map<String, dynamic> record = Map.of(widget.initial);
  bool busy = false;
  String? error;
  String get path =>
      'patients/${widget.patient['public_id']}/appointments/${record['id']}';

  @override
  void initState() {
    super.initState();
    refresh();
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
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> loadRecord() async {
    final response = await widget.api.request('GET', path);
    if (mounted) {
      setState(
        () => record = Map<String, dynamic>.from(response['data'] as Map),
      );
    }
  }

  Future<void> refresh() => run(loadRecord);

  Future<void> action(AppointmentAction action) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PatientAppointmentActionPage(
          api: widget.api,
          patient: widget.patient,
          appointment: record,
          action: action,
        ),
      ),
    );
    if (changed == true && mounted) await refresh();
  }

  Future<void> payment() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PatientBookingFlowPage(
          api: widget.api,
          patient: widget.patient,
          initialAppointment: record,
        ),
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> queue() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PatientAppointmentQueuePage(
          api: widget.api,
          patient: widget.patient,
          appointment: record,
        ),
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> scan() async {
    final start = DateTime.tryParse(
      record['starts_at']?.toString() ?? '',
    )?.toLocal();
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => FacilityQrScanPage(
          canScan: start != null && DateUtils.isSameDay(start, DateTime.now()),
        ),
      ),
    );
    if (code == null || !mounted) return;
    var checkedIn = false;
    await run(() async {
      await widget.api.request('POST', '$path/check-in', {'code': code});
      await loadRecord();
      if (mounted) {
        TheraFeedback.success(context, message: 'تم تسجيل الوصول'.tr(context));
        checkedIn = true;
      }
    });
    if (checkedIn && mounted) await queue();
  }

  @override
  Widget build(BuildContext context) {
    final status = record['status'];
    final active = ['confirmed', 'pending_payment'].contains(status);
    final paid = (record['paid_minor'] as num?)?.toInt() ?? 0;
    final refunded = (record['refunded_minor'] as num?)?.toInt() ?? 0;
    final remaining = (record['remaining_minor'] as num?)?.toInt() ?? 0;
    final policy = record['payment_policy'] as Map? ?? {};
    final queueState = record['queue_state'];
    final canPay =
        remaining > 0 &&
        ((active &&
                (status == 'pending_payment' ||
                    (record['required_minor'] as num? ?? 0) > paid ||
                    queueState == 'waiting_payment')) ||
            (status == 'completed' &&
                policy['remaining_timing'] == 'after_visit'));
    final change = record['change'] is Map ? record['change'] as Map : null;
    final source = {
      'patient_app': 'حجز من التطبيق',
      'doctor': 'حجزه الطبيب',
      'facility': 'حجزه المركز',
    }[record['source']];
    return TheraAccountPage(
      title: 'تفاصيل الموعد',
      busy: busy,
      error: error,
      onRetry: refresh,
      onRefresh: refresh,
      children: [
        BookingIdentity(patient: widget.patient),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            AccountBadge(
              bookingDisplayState(record),
              warning: !['confirmed', 'completed'].contains(status),
            ),
            if (status == 'confirmed' && change?['kind'] == 'rescheduled')
              const AccountBadge('تغيّر الموعد', blue: true),
            if (source != null) AccountBadge(source, blue: true),
            if (record['is_test'] == true)
              const AccountBadge('تجريبي', warning: true),
          ],
        ),
        if (change != null)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  (change['kind'] == 'rescheduled'
                          ? 'تفاصيل تغيير الموعد'
                          : 'تفاصيل الإلغاء')
                      .tr(context),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (change['by'] != null)
                  AccountValue(
                    change['kind'] == 'rescheduled'
                        ? 'عدّل الموعد'
                        : 'ألغى الموعد',
                    {
                          'patient_app': 'أنت',
                          'doctor': 'الطبيب',
                          'facility': 'المركز',
                        }[change['by']] ??
                        'غير محدد',
                  ),
                if (change['from_starts_at'] != null)
                  AccountValue(
                    'الموعد السابق',
                    accountDate(change['from_starts_at'], time: true),
                  ),
                if (change['kind'] == 'rescheduled' &&
                    change['starts_at'] != null)
                  AccountValue(
                    'الموعد الجديد',
                    accountDate(change['starts_at'], time: true),
                  ),
                if (change['reason'] != null)
                  AccountValue('السبب', '${change['reason']}'),
              ],
            ),
          ),
        BookingSummary(appointment: record),
        if (record['bank_transfer']?['status'] == 'pending')
          const AccountNote('الحوالة بانتظار مراجعة إدارة ثيرا'),
        if (record['bank_transfer']?['status'] == 'rejected')
          AccountNote(
            '${'لم تُعتمد الحوالة'.tr(context)}: ${record['bank_transfer']['review_reason'] ?? ''}',
          ),
        if (active || status == 'completed' || paid > 0 || refunded > 0)
          AccountCard(
            child: Column(
              children: [
                AccountValue(
                  status == 'cancelled' ? 'الرصيد المحفوظ' : 'المدفوع',
                  bookingMoney(paid, record['currency'] as String),
                ),
                if (status != 'cancelled')
                  AccountValue(
                    'المتبقي',
                    bookingMoney(remaining, record['currency'] as String),
                  ),
                if (refunded > 0)
                  AccountValue(
                    'المسترد',
                    bookingMoney(refunded, record['currency'] as String),
                  ),
              ],
            ),
          ),
        if (status == 'cancelled' && paid > 0 && record['is_test'] != true)
          const AccountNote(
            'تابع قرار الإدارة ومبلغ الاسترداد وإثبات التحويل من صفحة متابعة الاسترداد.',
          ),
        if (status == 'cancelled' && record['bank_transfer'] != null)
          AccountButton(
            key: const ValueKey('appointment_refunds'),
            label: 'متابعة الاسترداد',
            secondary: true,
            onPressed: busy
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => PatientRefundsPage(
                          api: widget.api,
                          patient: widget.patient,
                          appointment: record,
                        ),
                      ),
                    );
                    if (mounted) await refresh();
                  },
          ),
        if (status == 'completed')
          AccountButton(
            label: record['visit_id'] == null
                ? 'السجل الصحي'
                : 'عرض ملخص الزيارة',
            onPressed: busy
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PatientRecordsPage(
                        api: widget.api,
                        patient: widget.patient,
                        document: record['visit_id'] is int
                            ? (type: 'visit', id: record['visit_id'] as int)
                            : null,
                      ),
                    ),
                  ),
          ),
        if (status == 'confirmed')
          AccountButton(
            key: const ValueKey('appointment_check_in'),
            icon: 'scan-line',
            label:
                [
                  'ready',
                  'called',
                  'in_visit',
                  'waiting_payment',
                ].contains(queueState)
                ? 'متابعة الدور'
                : 'تسجيل الوصول',
            onPressed: busy
                ? null
                : [
                    'ready',
                    'called',
                    'in_visit',
                    'waiting_payment',
                  ].contains(queueState)
                ? queue
                : scan,
          ),
        if (canPay)
          AccountButton(
            key: const ValueKey('appointment_payment'),
            label: record['payment_pending'] == true
                ? 'متابعة مراجعة الحوالة'
                : 'إرفاق حوالة الدفع',
            onPressed: busy ? null : payment,
          ),
        if (record['can_edit'] == true && record['payment_pending'] != true)
          AccountLink(
            key: const ValueKey('appointment_reschedule'),
            fontSize: 14,
            title: 'إعادة الجدولة',
            icon: 'calendar-clock',
            onTap: busy ? null : () => action(AppointmentAction.reschedule),
          ),
        if ((record['can_edit'] == true || status == 'pending_payment') &&
            record['payment_pending'] != true)
          AccountLink(
            key: const ValueKey('appointment_cancel'),
            fontSize: 14,
            title: 'إلغاء الموعد',
            icon: 'calendar-x',
            onTap: busy ? null : () => action(AppointmentAction.cancel),
          ),
        if (paid > 0)
          AccountLink(
            key: const ValueKey('appointment_receipt'),
            fontSize: 14,
            title: 'عرض إيصال الدفعة',
            icon: 'receipt-text',
            onTap: busy
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PatientAppointmentReceiptPage(
                        patient: widget.patient,
                        appointment: record,
                      ),
                    ),
                  ),
          ),
        if (status == 'completed')
          AccountLink(
            key: const ValueKey('appointment_review'),
            title: 'تقييم الزيارة',
            icon: 'star',
            onTap: busy ? null : () => action(AppointmentAction.review),
          ),
        if (status == 'completed')
          AccountLink(
            key: const ValueKey('appointment_facility_review'),
            title: 'تقييم المركز',
            icon: 'star',
            onTap: busy ? null : () => action(AppointmentAction.facilityReview),
          ),
        AccountButton(
          key: const ValueKey('appointment_all'),
          label: 'كل المواعيد',
          secondary: true,
          onPressed: busy
              ? null
              : () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => PatientBookingsPage(
                      api: widget.api,
                      patient: widget.patient,
                      initialTab: 1,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
