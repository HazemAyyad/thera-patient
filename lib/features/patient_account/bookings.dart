import '../../core/localization/patient_strings.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/services/patient_api.dart';
import 'qr_scan.dart';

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
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  @override
  State<PatientBookingsPage> createState() => _PatientBookingsPageState();
}

class _PatientBookingsPageState extends State<PatientBookingsPage> {
  final search = TextEditingController();
  List<dynamic> services = [], appointments = [];
  bool busy = false;
  String? error;
  Set<int> favorites = {};
  bool favoriteOnly = false;
  int servicePage = 1,
      serviceLastPage = 1,
      appointmentPage = 1,
      appointmentLastPage = 1;
  String city = '';
  int? specialtyId;
  String get path => 'patients/${widget.patient['public_id']}/appointments';
  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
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

  Future<void> reload() => run(() async {
    final results = await Future.wait([
      widget.api.request(
        'GET',
        'doctors?q=${Uri.encodeQueryComponent(search.text.trim())}&page=$servicePage&favorite_only=${favoriteOnly ? 1 : 0}${city.isEmpty ? '' : '&city=${Uri.encodeQueryComponent(city)}'}${specialtyId == null ? '' : '&specialty_id=$specialtyId'}',
      ),
      widget.api.request('GET', '$path?page=$appointmentPage'),
      widget.api.request('GET', 'favorites'),
    ]);
    if (mounted) {
      setState(() {
        services = results[0]['data'] as List;
        appointments = results[1]['data'] as List;
        favorites = (results[2]['data'] as List)
            .map((f) => (f['doctor_id'] as num).toInt())
            .toSet();
        serviceLastPage = (results[0]['meta']['last_page'] as num).toInt();
        appointmentLastPage = (results[1]['meta']['last_page'] as num).toInt();
      });
    }
  });
  Future<void> favorite(int id) => run(() async {
    final response = await widget.api.request(
      favorites.contains(id) ? 'DELETE' : 'PUT',
      'favorites/$id',
    );
    if (mounted) {
      setState(
        () => favorites = (response['data'] as List)
            .map((f) => (f['doctor_id'] as num).toInt())
            .toSet(),
      );
    }
  });
  Future<void> filter() => run(() async {
    final response = await widget.api.request('GET', 'doctor-filters');
    if (!mounted) return;
    final data = response['data'] as Map;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const PatientText('تصفية الأطباء'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: city,
                decoration: InputDecoration(labelText: 'المدينة'.tr(context)),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: PatientText('كل المدن'),
                  ),
                  for (final value in data['cities'] as List)
                    DropdownMenuItem(
                      value: value.toString(),
                      child: PatientText(value.toString()),
                    ),
                ],
                onChanged: (value) => setDialog(() => city = value ?? ''),
              ),
              DropdownButtonFormField<int>(
                initialValue: specialtyId,
                decoration: InputDecoration(labelText: 'التخصص'.tr(context)),
                items: [
                  const DropdownMenuItem<int>(
                    value: null,
                    child: PatientText('كل التخصصات'),
                  ),
                  for (final value in data['specialties'] as List)
                    DropdownMenuItem(
                      value: (value['id'] as num).toInt(),
                      child: PatientText('${value['name_ar']}'),
                    ),
                ],
                onChanged: (value) => setDialog(() => specialtyId = value),
              ),
              CheckboxListTile(
                value: favoriteOnly,
                onChanged: (value) =>
                    setDialog(() => favoriteOnly = value ?? false),
                title: const PatientText('المفضلة فقط'),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const PatientText('تطبيق'),
            ),
          ],
        ),
      ),
    );
    servicePage = 1;
  }).then((_) => reload());
  String money(dynamic amount, String currency) {
    final decimals = currency == 'JOD' ? 3 : 2;
    return '${((amount as num) / pow(10, decimals)).toStringAsFixed(decimals)} $currency';
  }

  String policy(Map data) {
    final p = data['payment_policy'] as Map?;
    if (p == null) return 'حسب سياسة الحجز المسجلة';
    return switch (p['type']) {
      'full' => 'دفع كامل عند الحجز',
      'percentage' => 'مقدم ${p['deposit_percent']}%',
      'none' => 'بدون مقدم',
      _ => 'حسب سياسة الطبيب',
    };
  }

  Future<String?> chooseTime(
    Map<String, dynamic> service, {
    int? appointmentId,
  }) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (date == null) return null;
    final day =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final availability = await widget.api.request(
      'GET',
      'services/${service['id']}/availability?date=$day',
    );
    if (!mounted) return null;
    final data = availability['data'] as Map;
    final slot = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const PatientText('اختر الوقت المتاح'),
        children: [
          if ((data['slots'] as List).isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: PatientText(
                data['note'] as String? ?? 'لا توجد أوقات متاحة',
              ),
            ),
          for (final time in data['slots'] as List)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, time.toString()),
              child: PatientText(time.toString()),
            ),
        ],
      ),
    );
    return slot == null ? null : '$day $slot';
  }

  Future<void> book(Map<String, dynamic> service) => run(() async {
    final selection = await chooseTime(service);
    if (selection == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const PatientText('تأكيد المستفيد والحجز'),
        content: PatientText(
          '${widget.patient['name']}\n${service['doctor']['name']}\n${service['facility']['name']}\n${service['name']}\n$selection\n${money(service['price_minor'], service['currency'] as String)}\n${policy(service)}',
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
    if (confirmed != true) return;
    await widget.api.request('POST', path, {
      'doctor_service_id': service['id'],
      'date': selection.split(' ')[0],
      'time': selection.split(' ')[1],
      'request_key': bookingRequestKey(),
    });
    final response = await widget.api.request('GET', path);
    if (mounted) setState(() => appointments = response['data'] as List);
  });
  Future<void> details(Map<String, dynamic> record) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AppointmentPage(
          api: widget.api,
          patient: widget.patient,
          initial: record,
        ),
      ),
    );
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: PatientText('الحجز — ${widget.patient['name']}'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'الأطباء والخدمات'),
            Tab(text: 'مواعيدي'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: busy ? null : reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: PatientText(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: TabBarView(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: search,
                        onSubmitted: (_) => reload(),
                        decoration: InputDecoration(
                          labelText: 'ابحث باسم الطبيب أو الخدمة'.tr(context),
                          suffixIcon: IconButton(
                            onPressed: busy ? null : reload,
                            icon: const Icon(Icons.search),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          OutlinedButton.icon(
                            onPressed: busy ? null : filter,
                            icon: const Icon(Icons.filter_list),
                            label: const PatientText(
                              'المدينة والتخصص والمفضلة',
                            ),
                          ),
                          if (!busy && services.isEmpty)
                            const ListTile(
                              title: PatientText(
                                'لا توجد خدمات متاحة مطابقة للبحث',
                              ),
                            ),
                          for (final raw in services)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: IconButton(
                                        tooltip: 'المفضلة'.tr(context),
                                        onPressed: busy
                                            ? null
                                            : () => favorite(
                                                (raw['doctor']['id'] as num)
                                                    .toInt(),
                                              ),
                                        icon: Icon(
                                          favorites.contains(
                                                raw['doctor']['id'],
                                              )
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                        ),
                                      ),
                                    ),
                                    PatientText(
                                      '${raw['doctor']['name']}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    PatientText(
                                      '${raw['doctor']['professional_title'] ?? ''}',
                                    ),
                                    if (raw['doctor']['professional_bio'] !=
                                        null)
                                      PatientText(
                                        '${raw['doctor']['professional_bio']}',
                                      ),
                                    PatientText(
                                      '${raw['facility']['name']} — ${raw['facility']['city']}',
                                    ),
                                    PatientText(
                                      '${raw['name']} — ${raw['duration_minutes']} ${'دقيقة'.tr(context)}',
                                    ),
                                    PatientText(
                                      money(
                                        raw['price_minor'],
                                        raw['currency'] as String,
                                      ),
                                    ),
                                    PatientText(policy(raw as Map)),
                                    if ((raw['doctor']['published_reviews_count']
                                                as num? ??
                                            0) >
                                        0)
                                      PatientText(
                                        'التقييم: ${raw['doctor']['patient_rating']} (${raw['doctor']['published_reviews_count']})',
                                      ),
                                    if (raw['instructions'] != null)
                                      PatientText('${raw['instructions']}'),
                                    FilledButton(
                                      onPressed: busy
                                          ? null
                                          : () => book(
                                              Map<String, dynamic>.from(raw),
                                            ),
                                      child: const PatientText('اختيار الموعد'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: busy || servicePage <= 1
                                    ? null
                                    : () {
                                        servicePage--;
                                        reload();
                                      },
                                child: const PatientText('السابق'),
                              ),
                              PatientText('$servicePage / $serviceLastPage'),
                              TextButton(
                                onPressed:
                                    busy || servicePage >= serviceLastPage
                                    ? null
                                    : () {
                                        servicePage++;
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
                RefreshIndicator(
                  onRefresh: reload,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: busy || appointmentPage <= 1
                                ? null
                                : () {
                                    appointmentPage--;
                                    reload();
                                  },
                            child: const PatientText('السابق'),
                          ),
                          PatientText(
                            '$appointmentPage / $appointmentLastPage',
                          ),
                          TextButton(
                            onPressed:
                                busy || appointmentPage >= appointmentLastPage
                                ? null
                                : () {
                                    appointmentPage++;
                                    reload();
                                  },
                            child: const PatientText('التالي'),
                          ),
                        ],
                      ),
                      if (!busy && appointments.isEmpty)
                        const ListTile(
                          title: PatientText('لا توجد مواعيد بعد'),
                        ),
                      for (final raw in appointments)
                        Card(
                          child: ListTile(
                            title: PatientText(
                              '${raw['doctor']['name']} — ${raw['service_name']}',
                            ),
                            subtitle: PatientText(
                              '${DateTime.parse(raw['starts_at'] as String).toLocal()}\n${bookingState(raw['status'])} ${raw['is_test'] == true ? '— تجريبي' : ''}',
                            ),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: busy
                                ? null
                                : () => details(Map<String, dynamic>.from(raw)),
                          ),
                        ),
                    ],
                  ),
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
