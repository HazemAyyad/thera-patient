import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_api_exception.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_success.dart';
import 'booking_widgets.dart';
import 'bookings.dart';

class PatientRefundsPage extends StatefulWidget {
  const PatientRefundsPage({
    super.key,
    required this.api,
    required this.patient,
    required this.appointment,
  });
  final PatientApi api;
  final Map<String, dynamic> patient, appointment;
  @override
  State<PatientRefundsPage> createState() => _PatientRefundsPageState();
}

class _PatientRefundsPageState extends State<PatientRefundsPage> {
  final reason = TextEditingController();
  final formKey = GlobalKey<FormState>();
  List<dynamic> refunds = [], transfers = [];
  bool busy = false;
  String? error, requestKey, requestReason;
  int? requestTransfer;
  String get path =>
      'patients/${widget.patient['public_id']}/appointments/${widget.appointment['id']}/refunds';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  void apply(Map<String, dynamic> result) {
    refunds = result['data'] as List;
    transfers = result['transfers'] as List;
  }

  Future<void> run(
    Future<void> Function() action, {
    bool notifyError = false,
  }) async {
    if (busy) return;
    if (notifyError) TheraFeedback.dismiss();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = notifyError ? null : e.toString();
          if (e is PatientApiException &&
              [401, 403, 404].contains(e.statusCode)) {
            refunds = [];
            transfers = [];
          }
        });
        if (notifyError) TheraFeedback.error(context, message: e.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refresh() => run(() async {
    final result = await widget.api.request('GET', path);
    if (mounted) setState(() => apply(result));
  });

  Future<void> submit(Map transfer) async {
    if (formKey.currentState?.validate() != true) return;
    await run(() async {
      requestKey ??= bookingRequestKey();
      requestReason ??= reason.text.trim();
      requestTransfer ??= transfer['id'] as int;
      Map<String, dynamic> result;
      try {
        result = await widget.api.request('POST', path, {
          'transfer_id': requestTransfer,
          'reason': requestReason,
          'request_key': requestKey,
        });
      } on PatientApiException catch (e) {
        if ([400, 409, 422].contains(e.statusCode)) {
          requestKey = null;
          requestReason = null;
          requestTransfer = null;
        }
        rethrow;
      }
      if (mounted) {
        setState(() {
          apply(result);
          requestKey = null;
          requestReason = null;
          requestTransfer = null;
          reason.clear();
        });
        TheraFeedback.success(
          context,
          message: 'تم إرسال طلب الاسترداد للمراجعة'.tr(context),
        );
      }
    }, notifyError: true);
  }

  Future<void> save(Map refund) => run(() async {
    final bytes = await widget.api.download(refund['proof_path'] as String);
    final mime = refund['proof_mime'] as String? ?? 'application/pdf';
    final extension = mime == 'image/png'
        ? 'png'
        : mime == 'image/jpeg'
        ? 'jpg'
        : 'pdf';
    await FilePicker.saveFile(
      fileName: 'THERA-refund-${refund['id']}.$extension',
      bytes: bytes,
      mimeType: mime,
    );
  }, notifyError: true);

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'متابعة الاسترداد',
    busy: busy,
    error: error,
    onRefresh: refresh,
    children: [
      BookingIdentity(patient: widget.patient),
      BookingSummary(appointment: widget.appointment),
      if (widget.appointment['is_test'] == true)
        const AccountNote('استرداد تجريبي؛ لا يمثل تحويل أموال حقيقيًا.'),
      const AccountNote(
        'تراجع إدارة ثيرا الطلب وفق سياسة الإلغاء. اعتماد الطلب لا يعني تحويل المبلغ؛ يظهر إثبات التحويل بعد توثيقه.',
      ),
      if (!busy &&
          refunds.isEmpty &&
          transfers.every((t) => t['can_request'] != true))
        const AccountNote(
          'لا توجد حوالة معتمدة برصيد متاح للاسترداد لهذا الموعد.',
        ),
      if (transfers.any((t) => t['can_request'] == true))
        Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TheraFieldLabel(
                label: 'سبب طلب الاسترداد',
                child: TextFormField(
                  key: const ValueKey('refund_reason'),
                  controller: reason,
                  readOnly: busy || requestKey != null,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  style: TheraProfileForm.inputStyle,
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'هذا الحقل مطلوب'.tr(context)
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              for (final transfer in transfers.where(
                (t) => t['can_request'] == true,
              )) ...[
                AccountCard(
                  child: Column(
                    children: [
                      AccountValue('رقم الحوالة', '#${transfer['id']}'),
                      AccountValue(
                        'الرصيد المتاح للمراجعة',
                        bookingMoney(
                          transfer['available_minor'],
                          transfer['currency'] as String,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AccountButton(
                        key: ValueKey('refund_request_${transfer['id']}'),
                        label: requestKey == null
                            ? 'طلب استرداد'
                            : 'إعادة إرسال نفس الطلب',
                        onPressed:
                            busy ||
                                (requestTransfer != null &&
                                    requestTransfer != transfer['id'])
                            ? null
                            : () => submit(transfer as Map),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      for (final refund in refunds)
        AccountCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${'طلب الاسترداد'.tr(context)} #${refund['id']}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              AccountValue(
                'الحالة',
                ({
                          'pending': 'قيد المراجعة',
                          'approved': 'معتمد بانتظار التحويل',
                          'completed': 'تم الاسترداد',
                          'rejected': 'مرفوض',
                        }[refund['status']] ??
                        '${refund['status']}')
                    .tr(context),
              ),
              AccountValue(
                'المبلغ',
                bookingMoney(
                  refund['amount_minor'],
                  refund['currency'] as String,
                ),
              ),
              AccountValue('رقم الحوالة', '#${refund['transfer_id']}'),
              AccountValue('سبب الطلب', '${refund['reason']}'),
              if (refund['review_reason'] != null)
                AccountValue('سبب القرار', '${refund['review_reason']}'),
              if (refund['reference'] != null)
                AccountValue('مرجع الاسترداد', '${refund['reference']}'),
              if (refund['completed_at'] != null)
                AccountValue(
                  'وقت توثيق التحويل',
                  accountDate(refund['completed_at'], time: true),
                ),
              if (refund['status'] == 'completed' &&
                  refund['proof_path'] != null)
                AccountButton(
                  key: ValueKey('refund_proof_${refund['id']}'),
                  label: 'تنزيل إثبات الاسترداد',
                  secondary: true,
                  onPressed: busy ? null : () => save(refund as Map),
                ),
            ],
          ),
        ),
    ],
  );
}
