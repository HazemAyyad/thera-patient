import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_api_exception.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_doctor_card.dart';
import 'booking_widgets.dart';
import 'bank_transfer.dart';
import 'bookings.dart';

enum _BookingStep {
  doctors,
  filters,
  doctor,
  center,
  service,
  datetime,
  review,
  payment,
  pending,
  failed,
  unavailable,
  success,
}

class PatientBookingFlowPage extends StatefulWidget {
  const PatientBookingFlowPage({
    super.key,
    required this.api,
    required this.patient,
    this.initialServices = const [],
    this.initialAppointment,
    this.bookingFacility,
    this.suggestedDate,
  });
  final DateTime? suggestedDate;
  final PatientApi api;
  final Map<String, dynamic> patient;
  final List<Map<String, dynamic>> initialServices;
  final Map<String, dynamic>? initialAppointment;
  final Map<String, dynamic>? bookingFacility;
  @override
  State<PatientBookingFlowPage> createState() => _PatientBookingFlowPageState();
}

class _PatientBookingFlowPageState extends State<PatientBookingFlowPage> {
  late _BookingStep step = widget.initialAppointment != null
      ? _BookingStep.payment
      : widget.initialServices.isEmpty
      ? _BookingStep.doctors
      : _BookingStep.doctor;
  late Map<String, dynamic> patient = Map.of(widget.patient);
  List<Map<String, dynamic>> profiles = [], directory = [], doctorServices = [];
  List<dynamic> cities = [], specialties = [];
  final search = TextEditingController();
  Map<String, dynamic>? doctor, facility, service, record;
  DateTime date = DateUtils.dateOnly(DateTime.now());
  String? time, error, slotError, city, notice;
  int? specialty;
  int page = 1, lastPage = 1, slotVersion = 0;
  List<String> slots = [];
  bool busy = false, slotsBusy = false, creationUncertain = false;
  String? requestKey;
  Map<String, dynamic>? bookingBody;
  final favorites = <dynamic>{};
  String get appointmentPath =>
      'patients/${patient['public_id']}/appointments/${record!['id']}';

  @override
  void initState() {
    super.initState();
    final suggested = widget.suggestedDate;
    if (suggested != null &&
        !suggested.isBefore(date) &&
        !suggested.isAfter(DateTime(date.year + 1, date.month, date.day))) {
      date = DateUtils.dateOnly(suggested);
    }
    initialize();
  }

  @override
  void dispose() {
    search.dispose();
    slotVersion++;
    super.dispose();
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

  Future<void> initialize() => run(() async {
    if (widget.initialAppointment != null) {
      record = Map.of(widget.initialAppointment!);
      profiles = [patient];
      final fresh = await widget.api.request('GET', appointmentPath);
      if (mounted) {
        setState(() {
          record = Map<String, dynamic>.from(fresh['data'] as Map);
          step = record!['payment_pending'] == true
              ? _BookingStep.pending
              : _BookingStep.payment;
        });
      }
      return;
    }
    final response = await widget.api.request('GET', 'patients');
    final available = (response['data'] as List)
        .map((p) => Map<String, dynamic>.from(p as Map))
        .toList();
    if (!mounted) return;
    profiles = available.isEmpty ? [patient] : available;
    final matches = profiles.where(
      (p) => p['public_id'] == patient['public_id'],
    );
    patient = matches.isEmpty ? profiles.first : {...patient, ...matches.first};
    if (widget.initialServices.isNotEmpty) {
      doctor = Map<String, dynamic>.from(
        widget.initialServices.first['doctor'] as Map,
      );
      await loadDoctorServices();
      if (mounted && widget.bookingFacility != null) {
        facility = widget.bookingFacility;
        go(_BookingStep.service);
      }
    } else {
      final filters = await widget.api.request('GET', 'doctor-filters');
      final values = filters['data'] is Map ? filters['data'] as Map : {};
      cities = values['cities'] as List? ?? [];
      specialties = values['specialties'] as List? ?? [];
      await loadDirectory();
    }
    try {
      final result = await widget.api.request('GET', 'favorites');
      favorites.addAll((result['data'] as List).map((p) => p['doctor_id']));
    } catch (_) {}
    if (mounted) setState(() {});
  });

  Future<void> loadDirectory() async {
    final response = await widget.api.request(
      'GET',
      'doctors?q=${Uri.encodeQueryComponent(search.text.trim())}&page=$page${city == null ? '' : '&city=${Uri.encodeQueryComponent(city!)}'}${specialty == null ? '' : '&specialty_id=$specialty'}',
    );
    if (mounted) {
      setState(() {
        directory = (response['data'] as List)
            .map((s) => Map<String, dynamic>.from(s as Map))
            .toList();
        lastPage = (response['meta']?['last_page'] as num?)?.toInt() ?? 1;
      });
    }
  }

  Future<void> loadDoctorServices() async {
    final all = <Map<String, dynamic>>[];
    var next = 1, last = 1;
    final facilityId = widget.bookingFacility?['id'];
    do {
      final result = await widget.api.request(
        'GET',
        'doctors?q=${Uri.encodeQueryComponent(doctor!['name'].toString())}&page=$next${facilityId == null ? '' : '&facility_id=$facilityId'}',
      );
      all.addAll(
        (result['data'] as List)
            .where(
              (s) =>
                  s['doctor']['id'] == doctor!['id'] &&
                  (facilityId == null || s['facility']['id'] == facilityId),
            )
            .map((s) => Map<String, dynamic>.from(s as Map)),
      );
      last = (result['meta']?['last_page'] as num?)?.toInt() ?? 1;
      next++;
    } while (next <= last && mounted);
    if (mounted) setState(() => doctorServices = all);
  }

  Future<void> selectDoctor(Map<String, dynamic> value) => run(() async {
    doctor = Map<String, dynamic>.from(value['doctor'] as Map);
    facility = null;
    service = null;
    time = null;
    await loadDoctorServices();
    if (mounted) setState(() => step = _BookingStep.doctor);
  });

  Future<void> toggleFavorite(Map<String, dynamic> value) => run(() async {
    final favorite = favorites.contains(value['id']);
    await widget.api.request(
      favorite ? 'DELETE' : 'PUT',
      'favorites/${value['id']}',
    );
    if (!mounted) return;
    setState(() {
      if (favorite) {
        favorites.remove(value['id']);
      } else {
        favorites.add(value['id']);
      }
    });
    TheraFeedback.success(
      context,
      message: (favorite ? 'تمت الإزالة من المفضلة' : 'تمت الإضافة إلى المفضلة')
          .tr(context),
    );
  });

  void go(_BookingStep value) {
    slotVersion++;
    setState(() {
      step = value;
      error = null;
      notice = null;
      slotsBusy = false;
    });
  }

  void back() {
    if (busy) return;
    if (creationUncertain) {
      setState(() => error = 'تحقق من محاولة الحجز السابقة أولًا'.tr(context));
      return;
    }
    if (record != null) {
      Navigator.pop(context);
      return;
    }
    switch (step) {
      case _BookingStep.filters:
        go(_BookingStep.doctors);
      case _BookingStep.doctor:
        if (widget.initialServices.isNotEmpty) {
          Navigator.pop(context);
        } else {
          go(_BookingStep.doctors);
        }
      case _BookingStep.center:
        go(_BookingStep.doctor);
      case _BookingStep.service:
        if (widget.bookingFacility != null) {
          Navigator.pop(context);
        } else {
          go(_BookingStep.center);
        }
      case _BookingStep.datetime:
        go(_BookingStep.service);
      case _BookingStep.review:
        go(_BookingStep.datetime);
        loadSlots(date, preserveSelection: true);
      case _BookingStep.unavailable:
        go(_BookingStep.datetime);
        loadSlots(date);
      default:
        Navigator.pop(context);
    }
  }

  Future<void> loadSlots(
    DateTime value, {
    bool preserveSelection = false,
  }) async {
    final version = ++slotVersion;
    final previous = preserveSelection ? time : null;
    if (!creationUncertain) {
      requestKey = null;
      bookingBody = null;
    }
    setState(() {
      date = DateUtils.dateOnly(value);
      time = null;
      slots = [];
      slotError = null;
      slotsBusy = true;
    });
    try {
      final response = await widget.api.request(
        'GET',
        'services/${service!['id']}/availability?date=${date.toIso8601String().split('T').first}',
      );
      if (mounted && version == slotVersion) {
        setState(() {
          slots = (response['data']['slots'] as List)
              .map((s) => s.toString())
              .toList();
          if (slots.contains(previous)) time = previous;
        });
      }
    } catch (e) {
      if (mounted && version == slotVersion) {
        setState(() => slotError = e.toString());
      }
    } finally {
      if (mounted && version == slotVersion) setState(() => slotsBusy = false);
    }
  }

  Future<void> confirm() => run(() async {
    if (patient['booking_enabled'] != true) {
      throw Exception('وثّق الهاتف لتفعيل الحجز'.tr(context));
    }
    requestKey ??= bookingRequestKey();
    bookingBody ??= {
      'doctor_service_id': service!['id'],
      'date': date.toIso8601String().split('T').first,
      'time': time,
      'request_key': requestKey,
    };
    try {
      final result = await widget.api.request(
        'POST',
        'patients/${patient['public_id']}/appointments',
        bookingBody,
      );
      if (!mounted) return;
      setState(() {
        record = Map<String, dynamic>.from(result['data'] as Map);
        creationUncertain = false;
        step = record!['status'] == 'confirmed'
            ? _BookingStep.success
            : _BookingStep.payment;
      });
    } on PatientValidationException catch (e) {
      creationUncertain = false;
      if (e.errors.containsKey('time')) {
        requestKey = null;
        bookingBody = null;
        if (mounted) {
          setState(() {
            time = null;
            step = _BookingStep.unavailable;
          });
        }
      }
      rethrow;
    } on PatientApiException catch (e) {
      creationUncertain =
          e.statusCode == null ||
          (e.statusCode ?? 0) < 300 ||
          (e.statusCode ?? 0) >= 500;
      rethrow;
    } catch (_) {
      creationUncertain = true;
      rethrow;
    }
  });

  Future<void> resolve() => run(() async {
    final result = await widget.api.request('GET', appointmentPath);
    if (!mounted) return;
    setState(() {
      record = Map<String, dynamic>.from(result['data'] as Map);
      final transferStatus = record!['bank_transfer']?['status'];
      if (transferStatus == 'approved' &&
          ['confirmed', 'completed'].contains(record!['status'])) {
        step = _BookingStep.success;
      } else if (['expired', 'cancelled'].contains(record!['status']) ||
          ['rejected', 'expired'].contains(transferStatus)) {
        step = _BookingStep.failed;
      } else if (record!['payment_pending'] == true) {
        step = _BookingStep.pending;
      } else {
        step = _BookingStep.payment;
      }
    });
  });

  Widget heading(String label) => Text(
    label.tr(context),
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  );
  Widget button(
    String key,
    String label,
    VoidCallback? action, {
    bool secondary = false,
  }) => AccountButton(
    key: ValueKey(key),
    label: label,
    onPressed: busy ? null : action,
    secondary: secondary,
  );
  Widget get identity => BookingIdentity(
    patient: patient,
    profiles: profiles,
    onChanged: busy || record != null || creationUncertain
        ? null
        : (p) => setState(() {
            patient = Map.of(p);
            requestKey = null;
            bookingBody = null;
          }),
  );
  Widget summary({bool appointment = false}) => BookingSummary(
    service: appointment ? null : service,
    appointment: appointment ? record : null,
    date: date,
    time: time,
  );

  List<Widget> get content {
    final groups = <dynamic, List<Map<String, dynamic>>>{};
    for (final s in directory) {
      groups.putIfAbsent(s['doctor']['id'], () => []).add(s);
    }
    final locations = <dynamic, Map<String, dynamic>>{};
    for (final s in doctorServices) {
      locations[s['facility']['id']] = Map<String, dynamic>.from(
        s['facility'] as Map,
      );
    }
    switch (step) {
      case _BookingStep.doctors:
        return [
          Row(
            children: [
              Expanded(child: heading('الأطباء والخدمات')),
              TextButton(
                onPressed: busy ? null : () => go(_BookingStep.filters),
                child: Text('تصفية'.tr(context)),
              ),
            ],
          ),
          TextField(
            key: const ValueKey('booking_search'),
            controller: search,
            decoration: InputDecoration(
              hintText: 'البحث عن طبيب'.tr(context),
              suffixIcon: IconButton(
                tooltip: 'البحث'.tr(context),
                onPressed: busy
                    ? null
                    : () {
                        page = 1;
                        run(loadDirectory);
                      },
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) {
              page = 1;
              run(loadDirectory);
            },
          ),
          for (final group in groups.values)
            TheraDoctorCard(
              doctor: Map<String, dynamic>.from(group.first['doctor'] as Map),
              favorite: favorites.contains(group.first['doctor']['id']),
              onFavorite: busy
                  ? null
                  : () => toggleFavorite(
                      Map<String, dynamic>.from(group.first['doctor'] as Map),
                    ),
              onOpen: busy ? null : () => selectDoctor(group.first),
              openKey: ValueKey(
                'booking_doctor_${group.first['doctor']['id']}',
              ),
            ),
          if (!busy && directory.isEmpty && error == null)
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
                          run(loadDirectory);
                        },
                  child: Text('السابق'.tr(context)),
                ),
                Text('$page / $lastPage'),
                TextButton(
                  onPressed: busy || page == lastPage
                      ? null
                      : () {
                          page++;
                          run(loadDirectory);
                        },
                  child: Text('التالي'.tr(context)),
                ),
              ],
            ),
        ];
      case _BookingStep.filters:
        return [
          DropdownButtonFormField<String>(
            initialValue: city ?? '',
            decoration: InputDecoration(labelText: 'المدينة'.tr(context)),
            isExpanded: true,
            items: [
              DropdownMenuItem(value: '', child: Text('كل المدن'.tr(context))),
              ...cities.map(
                (c) => DropdownMenuItem(
                  value: c.toString(),
                  child: Text(c.toString()),
                ),
              ),
            ],
            onChanged: (v) => setState(() => city = v == '' ? null : v),
          ),
          DropdownButtonFormField<int>(
            initialValue: specialty ?? 0,
            decoration: InputDecoration(labelText: 'التخصص'.tr(context)),
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: 0,
                child: Text('كل التخصصات'.tr(context)),
              ),
              ...specialties.map(
                (s) => DropdownMenuItem(
                  value: (s['id'] as num).toInt(),
                  child: Text(
                    '${s[Localizations.localeOf(context).languageCode == 'en' ? 'name_en' : 'name_ar']}',
                  ),
                ),
              ),
            ],
            onChanged: (v) => setState(() => specialty = v == 0 ? null : v),
          ),
          button('booking_filters_apply', 'عرض النتائج', () async {
            page = 1;
            await run(loadDirectory);
            if (mounted && error == null) go(_BookingStep.doctors);
          }),
        ];
      case _BookingStep.doctor:
        return [
          TheraDoctorCard(
            doctor: doctor ?? {},
            favorite: favorites.contains(doctor?['id']),
            onFavorite: busy ? null : () => toggleFavorite(doctor!),
            onOpen: null,
            favoriteKey: const ValueKey('booking_favorite'),
            showOpenButton: false,
            coverHeight: 205,
          ),
          if (doctor?['professional_bio'] != null) ...[
            heading('عن الطبيب'),
            Text(
              '${doctor!['professional_bio']}',
              style: const TextStyle(height: 1.8, color: accountMuted),
            ),
          ],
          heading('أماكن العمل'),
          for (final location in locations.values)
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading('${location['name']}'),
                  if (location['city'] != null)
                    AccountValue('المدينة', '${location['city']}'),
                  button(
                    'booking_profile_center_${location['id']}',
                    'اختيار المركز والحجز',
                    () {
                      facility = location;
                      go(_BookingStep.service);
                    },
                    secondary: true,
                  ),
                ],
              ),
            ),
          button(
            'booking_start',
            'اختيار المركز والحجز',
            () => go(_BookingStep.center),
          ),
        ];
      case _BookingStep.center:
        return [
          const BookingProgress(1),
          identity,
          heading('اختار المركز'),
          Text(
            'سعر الخدمة ومدتها والأوقات بتختلف حسب المكان.'.tr(context),
            style: const TextStyle(
              fontSize: 12,
              height: 1.8,
              color: accountMuted,
            ),
          ),
          for (final location in locations.values)
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading('${location['name']}'),
                  if (location['city'] != null)
                    AccountValue('المدينة', '${location['city']}'),
                  button(
                    'booking_center_${location['id']}',
                    'اختيار المركز',
                    () {
                      facility = location;
                      service = null;
                      time = null;
                      go(_BookingStep.service);
                    },
                    secondary: true,
                  ),
                ],
              ),
            ),
          if (!busy && locations.isEmpty && error == null)
            const AccountNote('لا توجد خدمات متاحة مطابقة للبحث'),
        ];
      case _BookingStep.service:
        return [
          const BookingProgress(2),
          identity,
          AccountCard(
            child: Column(
              children: [
                AccountValue('الطبيب', '${doctor!['name']}'),
                AccountValue('المركز', '${facility!['name']}'),
              ],
            ),
          ),
          heading('الخدمات في هذا المركز'),
          for (final s in doctorServices.where(
            (s) => s['facility']['id'] == facility!['id'],
          ))
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading('${s['name']}'),
                  AccountValue(
                    'المدة',
                    '${s['duration_minutes']} ${'دقيقة'.tr(context)}',
                  ),
                  AccountValue(
                    'السعر',
                    bookingMoney(s['price_minor'], s['currency'] as String),
                  ),
                  button('booking_service_${s['id']}', 'اختيار الخدمة', () {
                    service = s;
                    requestKey = null;
                    bookingBody = null;
                    go(_BookingStep.datetime);
                    loadSlots(date);
                  }, secondary: true),
                ],
              ),
            ),
          TextButton(
            onPressed: busy ? null : () => go(_BookingStep.center),
            child: Text('تغيير المركز'.tr(context)),
          ),
        ];
      case _BookingStep.datetime:
        return [
          const BookingProgress(3),
          identity,
          summary(),
          BookingSchedule(
            date: date,
            slots: slots,
            time: time,
            loading: slotsBusy,
            error: slotError,
            onDate: loadSlots,
            onTime: (v) => setState(() => time = v),
            onRetry: () => loadSlots(date),
          ),
          if (service?['instructions'] != null)
            AccountNote('${service!['instructions']}'),
          button(
            'booking_review',
            'مراجعة الحجز',
            time == null || slotsBusy ? null : () => go(_BookingStep.review),
          ),
        ];
      case _BookingStep.review:
        return [
          const BookingProgress(4),
          identity,
          summary(),
          BookingTotals(service: service!),
          if (creationUncertain)
            const AccountNote('تحقق من محاولة الحجز السابقة أولًا'),
          button(
            'booking_confirm',
            creationUncertain
                ? 'التحقق من محاولة الحجز السابقة'
                : dueAtBooking(service!) > 0
                ? 'المتابعة للدفع'
                : 'تأكيد الموعد',
            confirm,
          ),
        ];
      case _BookingStep.payment:
        return [
          const BookingProgress(5),
          identity,
          PatientBankTransferPanel(
            key: ValueKey('bank_transfer_${record!['id']}'),
            api: widget.api,
            patient: patient,
            appointment: record!,
            onBusyChanged: (value) {
              if (mounted) setState(() => busy = value);
            },
            onSubmitted: (value) {
              if (mounted) {
                setState(() {
                  record = value;
                  busy = false;
                  step = _BookingStep.pending;
                });
              }
            },
          ),
        ];
      case _BookingStep.pending:
        return [
          identity,
          heading('الحوالة بانتظار مراجعة إدارة ثيرا'),
          const AccountNote(
            'تم استلام المرفق. رفع الحوالة لا يؤكد الدفع أو الموعد قبل اعتماد إدارة ثيرا.',
          ),
          summary(appointment: true),
          button('booking_resolve', 'التحقق من الحالة', resolve),
          button(
            'booking_pending_details',
            'تفاصيل الموعد',
            openDetails,
            secondary: true,
          ),
        ];
      case _BookingStep.failed:
        return [
          identity,
          TheraFeedbackCard(
            message:
                '${'لم تُعتمد الحوالة'.tr(context)}: ${record!['bank_transfer']?['review_reason'] ?? bookingState(record!['status']).tr(context)}',
            isError: true,
          ),
          summary(appointment: true),
          if (['pending_payment', 'confirmed'].contains(record!['status']) &&
              record!['bank_transfer']?['status'] == 'rejected')
            button(
              'booking_retry_payment',
              'إرفاق حوالة أخرى',
              () => go(_BookingStep.payment),
            ),
          button(
            'booking_failed_details',
            'تفاصيل الموعد',
            openDetails,
            secondary: true,
          ),
        ];
      case _BookingStep.unavailable:
        return [
          identity,
          const TheraFeedbackCard(
            message: 'هذا الوقت لم يعد متاحًا',
            isError: true,
          ),
          summary(),
          button('booking_replace_time', 'اختيار وقت ثاني', () {
            go(_BookingStep.datetime);
            loadSlots(date);
          }),
        ];
      case _BookingStep.success:
        return [
          identity,
          TheraSuccessCard(
            message:
                (widget.initialAppointment == null
                        ? 'تم تأكيد موعدك'
                        : 'تم اعتماد الحوالة')
                    .tr(context),
          ),
          summary(appointment: true),
          button('booking_success_details', 'عرض الموعد', openDetails),
          button(
            'booking_done',
            'العودة لمواعيدي',
            () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PatientBookingsPage(
                  api: widget.api,
                  patient: patient,
                  initialTab: 1,
                ),
              ),
            ),
            secondary: true,
          ),
        ];
    }
  }

  void openDetails() => Navigator.pushReplacement(
    context,
    MaterialPageRoute<void>(
      builder: (_) =>
          AppointmentPage(api: widget.api, patient: patient, initial: record!),
    ),
  );

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: switch (step) {
      _BookingStep.doctors => 'الأطباء والخدمات',
      _BookingStep.filters => 'تصفية',
      _BookingStep.doctor => 'ملف الطبيب',
      _BookingStep.center => 'الخدمة والمستفيد',
      _BookingStep.service => 'اختيار الخدمة',
      _BookingStep.datetime => 'اختيار الموعد',
      _BookingStep.review => 'مراجعة الحجز',
      _BookingStep.payment => 'الدفع',
      _BookingStep.pending => 'التحقق من الدفع',
      _BookingStep.failed => 'مراجعة الحوالة',
      _BookingStep.success => 'نجاح الحجز',
      _BookingStep.unavailable => 'الموعد غير متاح',
    },
    busy: busy,
    error: error,
    onBack: back,
    onRetry: step == _BookingStep.doctors ? () => run(loadDirectory) : null,
    children: [if (notice != null) AccountNote(notice!), ...content],
  );
}
