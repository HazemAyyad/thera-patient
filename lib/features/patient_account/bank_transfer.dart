import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_api_exception.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import 'bookings.dart';

class PatientBankTransferPanel extends StatefulWidget {
  const PatientBankTransferPanel({
    super.key,
    required this.api,
    required this.patient,
    required this.appointment,
    required this.onSubmitted,
    required this.onBusyChanged,
  });
  final PatientApi api;
  final Map<String, dynamic> patient, appointment;
  final ValueChanged<Map<String, dynamic>> onSubmitted;
  final ValueChanged<bool> onBusyChanged;
  @override
  State<PatientBankTransferPanel> createState() =>
      _PatientBankTransferPanelState();
}

class _PatientBankTransferPanelState extends State<PatientBankTransferPanel> {
  final reference = TextEditingController();
  PlatformFile? file;
  Uint8List? bytes;
  String? error, requestKey;
  bool busy = false, uncertain = false;
  @override
  void dispose() {
    reference.dispose();
    super.dispose();
  }

  Future<void> choose() async {
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (selected == null) return;
      final length = await selected.length();
      if (!mounted) return;
      if (length == null || length <= 0 || length > 5 * 1024 * 1024) {
        throw Exception('اختر صورة أو PDF بحجم لا يتجاوز 5 MB'.tr(context));
      }
      final content = await selected.readAsBytes();
      if (!mounted) return;
      setState(() {
        file = selected;
        bytes = content;
        requestKey = null;
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> submit() async {
    if (busy) return;
    if (file == null || bytes == null) {
      setState(() => error = 'أرفق صورة الحوالة أو ملف PDF أولًا'.tr(context));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    widget.onBusyChanged(true);
    requestKey ??= bookingRequestKey();
    try {
      final response = await widget.api.upload(
        'patients/${widget.patient['public_id']}/appointments/${widget.appointment['id']}/bank-transfers',
        {'request_key': requestKey!, 'reference': reference.text.trim()},
        file!.name,
        bytes!,
      );
      if (!mounted) return;
      uncertain = false;
      TheraFeedback.success(
        context,
        message: 'تم إرسال الحوالة للمراجعة'.tr(context),
      );
      widget.onSubmitted(Map<String, dynamic>.from(response['data'] as Map));
    } on PatientApiException catch (e) {
      if (mounted) {
        setState(() {
          uncertain =
              e.statusCode == null ||
              (e.statusCode ?? 0) < 300 ||
              (e.statusCode ?? 0) >= 500;
          error = e.toString();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          uncertain = true;
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bank = widget.appointment['bank_account'] as Map? ?? {};
    final transfer = widget.appointment['bank_transfer'] as Map?;
    final due =
        (widget.appointment['amount_due_minor'] as num?)?.toInt() ??
        ((widget.appointment['required_minor'] as num? ?? 0) -
                (widget.appointment['paid_minor'] as num? ?? 0))
            .toInt();
    final available =
        bank['available'] == true &&
        due > 0 &&
        [
          'pending_payment',
          'confirmed',
          'completed',
        ].contains(widget.appointment['status']);
    final image = file != null && !file!.name.toLowerCase().endsWith('.pdf');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountCard(
          child: AccountValue(
            'المبلغ المطلوب الآن',
            bookingMoney(
              due < 0 ? 0 : due,
              widget.appointment['currency'] as String,
            ),
          ),
        ),
        const SizedBox(height: 17),
        if (transfer?['status'] == 'rejected') ...[
          TheraMessage(
            message:
                '${'لم تُعتمد الحوالة'.tr(context)}: ${transfer?['review_reason'] ?? ''}',
          ),
          const SizedBox(height: 17),
        ],
        if (bank['available'] == true) ...[
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'التحويل إلى حساب ثيرا'.tr(context),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                AccountValue('البنك', '${bank['bank_name'] ?? ''}'),
                AccountValue('صاحب الحساب', '${bank['account_holder'] ?? ''}'),
                if (bank['account_number'] != null)
                  AccountValue('رقم الحساب', '${bank['account_number']}'),
                if (bank['iban'] != null)
                  AccountValue('IBAN', '${bank['iban']}'),
              ],
            ),
          ),
          const SizedBox(height: 17),
          if (bank['is_demo'] == true) ...[
            const AccountNote(
              'بيانات حساب افتراضية للاختبار فقط — لا تحوّل أموالًا حقيقية.',
            ),
            const SizedBox(height: 17),
          ],
          const AccountNote(
            'حوّل المبلغ المطلوب إلى حساب ثيرا، ثم أرفق الحوالة. تؤكد إدارة ثيرا الدفعة بعد مراجعتها.',
          ),
          const SizedBox(height: 17),
        ] else ...[
          const AccountNote(
            'بيانات التحويل غير متاحة حاليًا. تواصل مع دعم ثيرا قبل تحويل أي مبلغ.',
          ),
          const SizedBox(height: 17),
        ],
        if (widget.appointment['hold_expires_at'] != null) ...[
          AccountNote(
            '${'مهلة إرفاق الحوالة'.tr(context)}: ${accountDate(widget.appointment['hold_expires_at'], time: true)}',
          ),
          const SizedBox(height: 17),
        ],
        if (error != null) ...[
          TheraMessage(message: error!),
          const SizedBox(height: 17),
        ],
        if (available) ...[
          AccountButton(
            key: const ValueKey('transfer_pick'),
            label: file == null ? 'إرفاق الحوالة' : 'تغيير المرفق',
            secondary: true,
            onPressed: busy || uncertain ? null : choose,
          ),
          const SizedBox(height: 12),
          Text(
            'JPG / PNG / PDF · حتى 5 MB'.tr(context),
            style: const TextStyle(fontSize: 11, color: accountMuted),
          ),
          if (file != null) ...[
            const SizedBox(height: 12),
            Text(
              file!.name,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            if (image && bytes != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(
                    bytes!,
                    height: 160,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 17),
          TextFormField(
            key: const ValueKey('transfer_reference'),
            controller: reference,
            readOnly: busy || uncertain,
            maxLength: 100,
            decoration: InputDecoration(
              labelText: 'رقم مرجع الحوالة · اختياري'.tr(context),
            ),
          ),
          const SizedBox(height: 17),
          AccountButton(
            key: const ValueKey('transfer_submit'),
            label: uncertain
                ? 'إعادة التحقق من إرسال الحوالة'
                : 'إرسال الحوالة للمراجعة',
            onPressed: busy ? null : submit,
          ),
        ],
      ],
    );
  }
}
