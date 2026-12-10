import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_success.dart';
import 'booking_widgets.dart';
import 'bookings.dart';

enum AppointmentAction { cancel, reschedule, review, facilityReview }

class PatientAppointmentActionPage extends StatefulWidget {
  const PatientAppointmentActionPage({
    super.key,
    required this.api,
    required this.patient,
    required this.appointment,
    required this.action,
  });
  final PatientApi api;
  final Map<String, dynamic> patient, appointment;
  final AppointmentAction action;
  @override
  State<PatientAppointmentActionPage> createState() =>
      _PatientAppointmentActionPageState();
}

class _PatientAppointmentActionPageState
    extends State<PatientAppointmentActionPage> {
  final formKey = GlobalKey<FormState>();
  final reason = TextEditingController();
  bool busy = false, loading = false;
  String? error, slotError, time;
  List<String> slots = [];
  DateTime date = DateUtils.dateOnly(DateTime.now());
  int rating = 5, version = 0;
  bool get reschedule => widget.action == AppointmentAction.reschedule;
  bool get facilityReview => widget.action == AppointmentAction.facilityReview;
  bool get review =>
      widget.action == AppointmentAction.review || facilityReview;
  String get path =>
      'patients/${widget.patient['public_id']}/appointments/${widget.appointment['id']}';
  @override
  void initState() {
    super.initState();
    if (reschedule) loadSlots(date);
  }

  @override
  void dispose() {
    reason.dispose();
    version++;
    super.dispose();
  }

  Future<void> loadSlots(DateTime value) async {
    final current = ++version;
    setState(() {
      date = DateUtils.dateOnly(value);
      slots = [];
      time = null;
      loading = true;
      slotError = null;
    });
    try {
      final result = await widget.api.request(
        'GET',
        'services/${widget.appointment['doctor_service_id']}/availability?date=${date.toIso8601String().split('T').first}',
      );
      if (mounted && current == version) {
        setState(
          () => slots = (result['data']['slots'] as List)
              .map((s) => s.toString())
              .toList(),
        );
      }
    } catch (e) {
      if (mounted && current == version) {
        setState(() => slotError = e.toString());
      }
    } finally {
      if (mounted && current == version) setState(() => loading = false);
    }
  }

  Future<void> submit() async {
    if (busy || formKey.currentState?.validate() != true) return;
    if (reschedule && time == null) {
      setState(() => error = 'اختر وقتًا متاحًا أولًا'.tr(context));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.request(
        review ? 'PUT' : 'PATCH',
        review ? '$path/review' : path,
        review
            ? {
                'rating': rating,
                'comment': reason.text.trim(),
                if (facilityReview) 'target': 'facility',
              }
            : {
                'action': reschedule ? 'reschedule' : 'cancel',
                'revision': widget.appointment['revision'],
                'reason': reason.text.trim(),
                if (reschedule) ...{
                  'date': date.toIso8601String().split('T').first,
                  'time': time,
                },
              },
      );
      if (mounted) {
        TheraFeedback.success(
          context,
          message:
              (review
                      ? 'تم إرسال التقييم للمراجعة'
                      : reschedule
                      ? 'تم تحديث الموعد'
                      : 'تم إلغاء الموعد')
                  .tr(context),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraProfileForm(
    title: facilityReview
        ? 'تقييم المركز'
        : review
        ? 'تقييم الزيارة'
        : reschedule
        ? 'إعادة الجدولة'
        : 'تأكيد الإلغاء',
    formKey: formKey,
    busy: busy,
    error: error,
    saveKey: const ValueKey('appointment_action_submit'),
    saveLabel: review
        ? 'إرسال التقييم'
        : reschedule
        ? 'تأكيد الموعد الجديد'
        : 'تأكيد الإلغاء',
    onSave: submit,
    footer: review || reschedule
        ? null
        : AccountButton(
            key: const ValueKey('appointment_keep'),
            label: 'الاحتفاظ بالموعد',
            secondary: true,
            onPressed: busy ? null : () => Navigator.pop(context),
          ),
    children: [
      BookingIdentity(patient: widget.patient),
      if (!review) BookingSummary(appointment: widget.appointment),
      if (reschedule)
        BookingSchedule(
          date: date,
          slots: slots,
          time: time,
          loading: loading,
          error: slotError,
          onDate: loadSlots,
          onTime: (value) => setState(() => time = value),
          onRetry: () => loadSlots(date),
          disabled: busy,
        ),
      if (review) ...[
        Text(
          'كيف كانت زيارتك؟'.tr(context),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        Text(
          '${widget.appointment['doctor']['name']}',
          style: const TextStyle(color: accountMuted),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var value = 1; value <= 5; value++)
              IconButton(
                key: ValueKey('review_rating_$value'),
                tooltip: '$value / 5',
                onPressed: () => setState(() => rating = value),
                icon: Icon(
                  value <= rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: const Color(0xffbd8514),
                  size: 28,
                ),
              ),
          ],
        ),
      ],
      TheraFieldLabel(
        label: review
            ? 'شارك تجربتك · اختياري'
            : reschedule
            ? 'سبب التعديل'
            : 'سبب الإلغاء',
        child: TextFormField(
          key: const ValueKey('appointment_action_reason'),
          controller: reason,
          style: TheraProfileForm.inputStyle,
          minLines: 3,
          maxLines: 6,
          maxLength: review ? 1000 : 500,
          validator: (value) => !review && (value?.trim().isEmpty ?? true)
              ? 'هذا الحقل مطلوب'.tr(context)
              : null,
        ),
      ),
      if (review)
        const AccountNote('يُراجع تقييمك قبل ظهوره للآخرين.')
      else if (!reschedule)
        AccountNote(
          widget.appointment['is_test'] == true
              ? ((widget.appointment['bank_transfer'] as Map? ??
                            {})['status'] ==
                        'approved'
                    ? 'الدفع التجريبي لا يمثل تحصيلًا حقيقيًا. الاسترداد التجريبي يخضع لمراجعة الإدارة.'
                    : 'سيُعكس الدفع التجريبي بعد الإلغاء. لا يوجد تحصيل حقيقي.')
              : 'تُطبق سياسة الإلغاء المعتمدة لهذا الحجز؛ الإلغاء لا يَعِد باسترداد آلي.',
        ),
    ],
  );
}

class PatientAppointmentReceiptPage extends StatelessWidget {
  const PatientAppointmentReceiptPage({
    super.key,
    required this.patient,
    required this.appointment,
  });
  final Map<String, dynamic> patient, appointment;
  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'إيصال الدفعة',
    children: [
      BookingIdentity(patient: patient),
      BookingSummary(appointment: appointment),
      AccountCard(
        child: Column(
          children: [
            AccountValue('رقم الموعد', '${appointment['id']}'),
            AccountValue(
              appointment['status'] == 'cancelled'
                  ? 'الرصيد المحفوظ'
                  : 'المبلغ المدفوع',
              bookingMoney(
                appointment['paid_minor'],
                appointment['currency'] as String,
              ),
            ),
            if (appointment['status'] != 'cancelled')
              AccountValue(
                'المتبقي',
                bookingMoney(
                  appointment['remaining_minor'],
                  appointment['currency'] as String,
                ),
              ),
          ],
        ),
      ),
      if (appointment['status'] == 'cancelled' &&
          appointment['is_test'] != true)
        const AccountNote(
          'تابع قرار الإدارة ومبلغ الاسترداد وإثبات التحويل من صفحة متابعة الاسترداد.',
        ),
      if (appointment['is_test'] == true)
        const AccountNote(
          'إيصال عرض لدفعة تجريبية، وليس إيصال تحصيل مالي حقيقي.',
        ),
      AccountButton(
        label: 'العودة للموعد',
        secondary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

class PatientAppointmentQueuePage extends StatefulWidget {
  const PatientAppointmentQueuePage({
    super.key,
    required this.api,
    required this.patient,
    required this.appointment,
  });
  final PatientApi api;
  final Map<String, dynamic> patient, appointment;
  @override
  State<PatientAppointmentQueuePage> createState() =>
      _PatientAppointmentQueuePageState();
}

class _PatientAppointmentQueuePageState
    extends State<PatientAppointmentQueuePage>
    with WidgetsBindingObserver {
  late Map<String, dynamic> record = Map.of(widget.appointment);
  bool busy = false;
  String? error;
  Timer? timer;

  bool get isFinished => const [
    'completed',
    'cancelled',
    'no_show',
    'expired',
  ].contains(record['status']);

  IconData get stateIcon {
    if (record['status'] == 'completed') return Icons.task_alt;
    if (record['queue_state'] == 'called') {
      return Icons.notifications_active_outlined;
    }
    if (record['queue_state'] == 'in_visit') {
      return Icons.medical_services_outlined;
    }
    return Icons.hourglass_top_rounded;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    startTimer();
  }

  void startTimer() {
    timer?.cancel();
    if (isFinished) return;
    timer = Timer.periodic(const Duration(seconds: 20), (_) => load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      load();
      startTimer();
    } else {
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
        'patients/${widget.patient['public_id']}/appointments/${record['id']}',
      );
      if (mounted) {
        setState(
          () => record = Map<String, dynamic>.from(result['data'] as Map),
        );
        if (isFinished) timer?.cancel();
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'الوصول والانتظار',
    busy: busy,
    error: error,
    onRetry: load,
    onRefresh: load,
    children: [
      BookingIdentity(patient: widget.patient),
      BookingSummary(appointment: record),
      AccountCard(
        child: Column(
          children: [
            Icon(stateIcon, size: 54, color: accountBlue),
            const SizedBox(height: 16),
            Text(
              bookingState(
                isFinished ? record['status'] : record['queue_state'],
              ).tr(context),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            if (!isFinished &&
                ['ready', 'called'].contains(record['queue_state']) &&
                record['ahead'] != null)
              AccountValue('عدد المنتظرين قبلك', '${record['ahead']}'),
          ],
        ),
      ),
      const AccountNote(
        'يعرض الدور عدد المنتظرين فقط، دون أسماء أو بيانات مرضى آخرين.',
      ),
      AccountButton(
        label: 'تحديث الحالة',
        secondary: true,
        onPressed: busy ? null : load,
      ),
    ],
  );
}
