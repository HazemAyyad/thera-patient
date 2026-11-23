import '../doctor/view.dart';
import '../../core/shared_widgets/patient_panel.dart';
import '../../core/localization/patient_strings.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/services/patient_api.dart';
import 'qr_scan.dart';
import '../calender/view.dart';

class PatientBookingAction {
  PatientBookingAction(this.api, this.patient);
  final PatientApi api;
  final Map<String, dynamic> patient;
  Map<String, dynamic>? pending;
  Future<Map<String, dynamic>?> book(
    BuildContext context,
    Map<String, dynamic> service,
  ) async {
    if (patient['booking_enabled'] != true) {
      throw Exception('وثّق الهاتف لتفعيل الحجز'.tr(context));
    }
    if (pending != null && pending!['doctor_service_id'] != service['id']) {
      throw Exception('تحقق من محاولة الحجز السابقة أولًا'.tr(context));
    }
    if (pending == null) {
      final selection = await showDialog<String>(
        context: context,
        builder: (_) => CalenderPage(
          slotsForDate: (date) async {
            final day = date.toIso8601String().split('T').first;
            final result = await api.request(
              'GET',
              'services/${service['id']}/availability?date=$day',
            );
            return (result['data']['slots'] as List)
                .map((v) => v.toString())
                .toList();
          },
        ),
      );
      if (selection == null || !context.mounted) return null;
      final policy = service['payment_policy'] as Map;
      final policyText = policy['type'] == 'full'
          ? 'دفع كامل عند الحجز'
          : policy['type'] == 'percentage'
          ? 'مقدم ${policy['deposit_percent']}%'
          : 'بدون مقدم';
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const PatientText('تأكيد المستفيد والحجز'),
          content: PatientText(
            '${patient['name']}\n${service['doctor']['name']}\n${service['facility']['name']}\n${service['name']}\n$selection\n${bookingMoney(service['price_minor'], service['currency'] as String)}\n$policyText',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const PatientText('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const PatientText('متابعة'),
            ),
          ],
        ),
      );
      if (ok != true) return null;
      pending = {
        'doctor_service_id': service['id'],
        'date': selection.split(' ')[0],
        'time': selection.split(' ')[1],
        'request_key': bookingRequestKey(),
      };
    }
    final response = await api.request(
      'POST',
      'patients/${patient['public_id']}/appointments',
      pending,
    );
    pending = null;
    return Map<String, dynamic>.from(response['data'] as Map);
  }
}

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
  bool busy = false;
  String? error;
  int page = 1, lastPage = 1;
  String get path => 'patients/${widget.patient['public_id']}/appointments';
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request('GET', '$path?page=$page');
      if (mounted) {
        setState(() {
          appointments = result['data'] as List;
          lastPage = (result['meta']['last_page'] as num).toInt();
        });
      }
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
          patient: widget.patient,
          initial: appointment,
        ),
      ),
    );
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex: widget.initialTab,
    child: Scaffold(
      appBar: AppBar(
        title: PatientText('المستفيد: ${widget.patient['name']}'),
        bottom: TabBar(
          tabs: [
            Tab(text: 'الأطباء والخدمات'.tr(context)),
            Tab(text: 'مواعيدي'.tr(context)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: busy ? null : reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: TabBarView(
        children: [
          DoctorPage(searchTab: true, patient: widget.patient),
          RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (busy) const LinearProgressIndicator(),
                if (error != null)
                  PatientText(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (!busy && appointments.isEmpty)
                  const PatientText('لا توجد مواعيد بعد'),
                for (final row in appointments)
                  PatientPanel(
                    child: ListTile(
                      title: PatientText(
                        '${row['doctor']['name']} — ${row['service_name']}',
                      ),
                      subtitle: PatientText(
                        '${DateTime.parse(row['starts_at'] as String).toLocal()}\n${bookingState(row['status'])} ${row['is_test'] == true ? '— تجريبي' : ''}',
                      ),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () =>
                          details(Map<String, dynamic>.from(row as Map)),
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
                                reload();
                              },
                        child: const PatientText('السابق'),
                      ),
                      Text('$page / $lastPage'),
                      TextButton(
                        onPressed: busy || page >= lastPage
                            ? null
                            : () {
                                page++;
                                reload();
                              },
                        child: const PatientText('التالي'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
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
  bool payFull = false;
  Future<void> review() async {
    final comment = TextEditingController();
    double rating = 5;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const PatientText('تقييم زيارة مكتملة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PatientText('${rating.round()} / 5'),
                Slider(
                  value: rating,
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (value) => setDialog(() => rating = value),
                ),
                TextField(
                  controller: comment,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: 'تعليق اختياري'.tr(context),
                  ),
                ),
                const PatientText(
                  'التقييم يخضع للمراجعة قبل النشر. تجنب ذكر بياناتك الطبية الخاصة.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const PatientText('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const PatientText('إرسال للمراجعة'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await perform('PUT', '/review', {
        'rating': rating.round(),
        'comment': comment.text.trim(),
      });
    }
    comment.dispose();
  }

  Future<void> reschedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (date == null) return;
    setState(() => busy = true);
    try {
      final day =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final response = await widget.api.request(
        'GET',
        'services/${record['doctor_service_id']}/availability?date=$day',
      );
      if (!mounted) return;
      final slots = response['data']['slots'] as List;
      final selected = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const PatientText('اختيار الوقت الجديد'),
          children: [
            if (slots.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: PatientText('لا يوجد وقت متاح في هذا اليوم'),
              ),
            for (final slot in slots)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, slot.toString()),
                child: PatientText(slot.toString()),
              ),
          ],
        ),
      );
      if (selected != null) {
        await perform('PATCH', '', {
          'action': 'reschedule',
          'revision': record['revision'],
          'reason': 'أعاد المريض اختيار الموعد من التطبيق',
          'date': day,
          'time': selected,
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> scan() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const FacilityQrScanPage()),
    );
    if (code != null && mounted) {
      await perform('POST', '/check-in', {'code': code});
    }
  }

  late Map<String, dynamic> record = widget.initial;
  bool busy = false;
  String? error;
  String? paymentKey;
  String get path =>
      'patients/${widget.patient['public_id']}/appointments/${record['id']}';
  Future<void> perform(
    String method,
    String suffix,
    Map<String, dynamic>? body, {
    bool payment = false,
  }) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.request(method, '$path$suffix', body);
      if (payment) paymentKey = null;
      final r = await widget.api.request('GET', path);
      if (mounted) {
        setState(() => record = Map<String, dynamic>.from(r['data'] as Map));
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> cancel() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const PatientText('إلغاء الموعد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PatientText(
              'سيعكس المبلغ التجريبي. أي تحصيل حقيقي يعالجه الطبيب وفق السياسة المعتمدة.',
            ),
            TextField(
              controller: reason,
              decoration: InputDecoration(labelText: 'السبب'.tr(context)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const PatientText('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const PatientText('تأكيد الإلغاء'),
          ),
        ],
      ),
    );
    if (ok == true && reason.text.trim().isNotEmpty) {
      await perform('PATCH', '', {
        'action': 'cancel',
        'revision': record['revision'],
        'reason': reason.text.trim(),
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const PatientText('تفاصيل الموعد')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          PatientText(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        PatientText(
          '${widget.patient['name']}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        PatientText(
          '${record['doctor']['name']}\n${record['facility']['name']}\n${record['service_name']}\n${DateTime.parse(record['starts_at'] as String).toLocal()}',
        ),
        PatientText(
          'حالة الموعد: ${bookingState(record['status'])}\nحالة الدفع: ${bookingState(record['payment_status'])}\nالوصول والدور: ${bookingState(record['queue_state'])}',
        ),
        if (record['ahead'] != null)
          PatientText('عدد المنتظرين قبلك: ${record['ahead']}'),
        if (record['is_test'] == true)
          const PatientText(
            'موعد ودفع تجريبيان — لا يوجد تحصيل مالي حقيقي',
            style: TextStyle(color: Colors.deepOrange),
          ),
        PatientText(
          'القيمة: ${bookingMoney(record['price_minor'], record['currency'] as String)}\nالمطلوب عند الحجز: ${bookingMoney(record['required_minor'], record['currency'] as String)}\nالمدفوع: ${bookingMoney(record['paid_minor'], record['currency'] as String)}\nالمتبقي: ${bookingMoney(record['remaining_minor'], record['currency'] as String)}',
        ),
        if (record['hold_expires_at'] != null)
          PatientText(
            'مهلة التأكيد: ${DateTime.parse(record['hold_expires_at'] as String).toLocal()}',
          ),
        if (record['is_test'] == true &&
            [
              'pending_payment',
              'confirmed',
              'completed',
            ].contains(record['status'])) ...[
          CheckboxListTile(
            value: payFull,
            onChanged: busy
                ? null
                : (value) => setState(() => payFull = value ?? false),
            title: const PatientText('دفع المتبقي كاملًا إذا سمحت السياسة'),
          ),
          for (final outcome in ['succeeded', 'failed', 'pending'])
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () {
                      paymentKey ??= bookingRequestKey();
                      perform('POST', '/payments', {
                        'request_key': paymentKey,
                        'outcome': outcome,
                        'pay_full': payFull,
                      }, payment: true);
                    },
              child: PatientText(
                {
                  'succeeded': 'تجربة دفع ناجح',
                  'failed': 'تجربة دفع فاشل',
                  'pending': 'تجربة نتيجة غير معروفة',
                }[outcome]!,
              ),
            ),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => perform('POST', '/payments/resolve', null),
            child: const PatientText('التحقق من محاولة الدفع السابقة'),
          ),
        ],
        OutlinedButton(
          onPressed: busy ? null : () => perform('GET', '', null),
          child: const PatientText('تحديث حالة الموعد'),
        ),
        if (record['can_edit'] == true || record['status'] == 'pending_payment')
          OutlinedButton(
            onPressed: busy ? null : cancel,
            child: const PatientText('إلغاء الموعد'),
          ),
        if (record['can_edit'] == true)
          OutlinedButton(
            onPressed: busy ? null : reschedule,
            child: const PatientText('إعادة الجدولة'),
          ),
        if (record['status'] == 'confirmed')
          FilledButton(
            onPressed: busy ? null : scan,
            child: const PatientText('تسجيل الوصول بالرمز المطبوع'),
          ),
        if (record['status'] == 'completed')
          OutlinedButton(
            onPressed: busy ? null : review,
            child: const PatientText('تقييم الزيارة'),
          ),
      ],
    ),
  );
}
