import 'package:flutter/material.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_button.dart';
import '../../core/shared_widgets/thera_doctor_card.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';
import '../lab/diagnostic_directory.dart';
import '../doctor/view.dart';
import '../doctor_details/view.dart';
import '../patient_account/records.dart';
import '../patient_account/booking_flow.dart';

class HomePatientPicker extends StatefulWidget {
  const HomePatientPicker({
    super.key,
    required this.api,
    required this.selectedId,
  });
  final PatientApi api;
  final String selectedId;

  @override
  State<HomePatientPicker> createState() => _HomePatientPickerState();
}

class _HomePatientPickerState extends State<HomePatientPicker> {
  List<dynamic> patients = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await widget.api.request('GET', 'patients');
      if (mounted) setState(() => patients = response['data'] as List);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => TheraScaffold(
    appBar: AppBar(title: Text('اختيار المستفيد'.tr(context))),
    body: ListView(
      children: [
        Text(
          'لمن الرعاية اليوم؟'.tr(context),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('كل ملف له مواعيده وسجله الخاص.'.tr(context)),
        const SizedBox(height: AppSpacing.lg),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (error != null) ...[
          TheraMessage(message: error!),
          TextButton(
            onPressed: load,
            child: Text('إعادة المحاولة'.tr(context)),
          ),
        ],
        for (final patient in patients)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
              child: ListTile(
                key: ValueKey('choose_patient_${patient['public_id']}'),
                leading: const Icon(
                  Icons.person_outline,
                  color: AppColors.cobalt,
                ),
                title: Text('${patient['name']}'),
                subtitle: Text(
                  (patient['is_self'] == true
                          ? 'ملفي الشخصي'
                          : 'ملف تحت رعايتي')
                      .tr(context),
                ),
                trailing: patient['public_id'] == widget.selectedId
                    ? const Icon(Icons.check_circle, color: AppColors.cobalt)
                    : null,
                onTap: () => Navigator.pop(
                  context,
                  Map<String, dynamic>.from(patient as Map),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class HomeDirectoryPage extends StatefulWidget {
  const HomeDirectoryPage({
    super.key,
    required this.api,
    required this.patient,
    this.facilities = false,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  final bool facilities;

  @override
  State<HomeDirectoryPage> createState() => _HomeDirectoryPageState();
}

class _HomeDirectoryPageState extends State<HomeDirectoryPage> {
  List<dynamic> rows = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = <dynamic>[];
      if (widget.facilities) {
        int page = 1, lastPage = 1;
        do {
          final response = await widget.api.request(
            'GET',
            'doctors?page=$page',
          );
          if (!mounted) return;
          result.addAll(response['data'] as List);
          lastPage = (response['meta']?['last_page'] as num?)?.toInt() ?? 1;
          page++;
        } while (page <= lastPage);
      } else {
        final response = await widget.api.request('GET', 'doctor-filters');
        result.addAll(response['data']['specialties'] as List);
      }
      if (mounted) setState(() => rows = result);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> facilityServices(List<Map<String, dynamic>> services) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => TheraScaffold(
          appBar: AppBar(title: Text('${services.first['facility']['name']}')),
          body: ListView(
            children: services
                .map(
                  (service) => Card(
                    child: ListTile(
                      title: Text('${service['doctor']['name']}'),
                      subtitle: Text('${service['name']}'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DoctorDetailsPage(
                            services: [service],
                            patient: widget.patient,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final facilities = <Object, List<Map<String, dynamic>>>{};
    if (widget.facilities) {
      for (final row in rows) {
        facilities
            .putIfAbsent(row['facility']['id'] as Object, () => [])
            .add(Map<String, dynamic>.from(row as Map));
      }
    }
    final english = Localizations.localeOf(context).languageCode == 'en';
    return TheraScaffold(
      appBar: AppBar(
        title: Text(
          (widget.facilities ? 'المراكز والعيادات' : 'التخصصات').tr(context),
        ),
      ),
      body: ListView(
        children: [
          if (loading) const Center(child: CircularProgressIndicator()),
          if (error != null) ...[
            TheraMessage(message: error!),
            TextButton(
              onPressed: load,
              child: Text('إعادة المحاولة'.tr(context)),
            ),
          ],
          if (!loading && error == null && rows.isEmpty)
            TheraEmptyState(
              title: 'لا توجد خدمات متاحة حاليًا'.tr(context),
              description: 'تظهر الخدمات هنا عند توفرها.'.tr(context),
            ),
          if (widget.facilities)
            ...facilities.values.map(
              (services) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.apartment_outlined,
                      color: AppColors.cobalt,
                    ),
                    title: Text('${services.first['facility']['name']}'),
                    subtitle: Text(
                      '${services.first['facility']['city'] ?? ''}',
                    ),
                    onTap: () => facilityServices(services),
                  ),
                ),
              ),
            )
          else
            ...rows.map(
              (specialty) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.cobalt,
                    ),
                    title: Text(
                      '${specialty[english ? 'name_en' : 'name_ar'] ?? specialty['name_ar']}',
                    ),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DoctorPage(
                          patient: widget.patient,
                          initialSpecialty: (specialty['id'] as num).toInt(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class HomeFacilityCard extends StatelessWidget {
  const HomeFacilityCard({super.key, required this.facility, this.onOpen});

  final Map<String, dynamic> facility;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final photo = facility['photo_url'] as String?;
    final logo = facility['logo_url'] as String?;
    final rating = double.tryParse('${facility['patient_rating']}');
    final reviewCount =
        (facility['published_reviews_count'] as num?)?.toInt() ?? 0;
    const fallback = ColoredBox(
      color: Color(0xffeaf0fe),
      child: Center(
        child: Icon(
          Icons.apartment_outlined,
          size: 48,
          color: AppColors.cobalt,
        ),
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 196,
            child:
                (photo == null || photo.isEmpty) &&
                    (logo == null || logo.isEmpty)
                ? fallback
                : Image.network(
                    photo?.isNotEmpty == true ? photo! : logo!,
                    fit: photo?.isNotEmpty == true
                        ? BoxFit.cover
                        : BoxFit.contain,
                    errorBuilder: (_, _, _) => fallback,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${facility['name']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '${facility['city'] ?? ''}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
                if (rating != null && reviewCount > 0) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AccountBadge(
                      '${rating.toStringAsFixed(1)} / 5 · $reviewCount ${'مراجعة'.tr(context)}',
                      warning: true,
                    ),
                  ),
                ],
                if (onOpen != null) ...[
                  const SizedBox(height: 12),
                  AccountButton(
                    label: 'عرض الملف والخدمات',
                    secondary: true,
                    onPressed: onOpen,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HomeFacilityPage extends StatefulWidget {
  const HomeFacilityPage({
    super.key,
    required this.facility,
    required this.api,
    required this.patient,
  });

  final Map<String, dynamic> facility;
  final PatientApi api;
  final Map<String, dynamic> patient;

  @override
  State<HomeFacilityPage> createState() => _HomeFacilityPageState();
}

class _HomeFacilityPageState extends State<HomeFacilityPage> {
  late var doctors = loadDoctors();
  Future<void> book(List<List<Map<String, dynamic>>> doctors) async {
    final selected = doctors.length == 1
        ? doctors.single
        : await showModalBottomSheet<List<Map<String, dynamic>>>(
            context: context,
            builder: (context) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final services in doctors)
                    ListTile(
                      title: Text('${services.first['doctor']['name']}'),
                      onTap: () => Navigator.pop(context, services),
                    ),
                ],
              ),
            ),
          );
    if (!mounted || selected == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PatientBookingFlowPage(
          api: widget.api,
          patient: widget.patient,
          initialServices: selected,
          bookingFacility: widget.facility,
        ),
      ),
    );
  }

  Future<List<List<Map<String, dynamic>>>> loadDoctors() async {
    final groups = <Object?, List<Map<String, dynamic>>>{};
    final id = widget.facility['id'];
    var lastPage = 1;
    for (var page = 1; page <= lastPage && mounted; page++) {
      final response = await widget.api.request(
        'GET',
        'doctors?facility_id=$id&page=$page',
      );
      for (final row in response['data'] as List) {
        final service = Map<String, dynamic>.from(row as Map);
        if (service['facility']['id'].toString() == id.toString()) {
          groups.putIfAbsent(service['doctor']['id'], () => []).add(service);
        }
      }
      lastPage = (response['meta']?['last_page'] as num?)?.toInt() ?? 1;
    }
    return groups.values.toList();
  }

  @override
  Widget build(BuildContext context) => TheraScaffold(
    appBar: AppBar(centerTitle: true, title: Text('ملف المركز'.tr(context))),
    body: FutureBuilder(
      future: doctors,
      builder: (context, snapshot) => ListView(
        children: [
          HomeFacilityCard(facility: widget.facility),
          if (widget.facility['address'] != null ||
              widget.facility['phone'] != null) ...[
            const SizedBox(height: 16),
            AccountCard(
              child: Column(
                children: [
                  if (widget.facility['address'] case final String address
                      when address.trim().isNotEmpty)
                    AccountValue('العنوان', address),
                  if (widget.facility['phone'] case final String phone
                      when phone.trim().isNotEmpty)
                    AccountValue('هاتف الاستقبال', phone),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'الأطباء'.tr(context),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (snapshot.connectionState != ConnectionState.done)
            const Center(child: CircularProgressIndicator())
          else if (snapshot.hasError) ...[
            TheraMessage(message: snapshot.error.toString()),
            TextButton(
              onPressed: () => setState(() => doctors = loadDoctors()),
              child: Text('إعادة المحاولة'.tr(context)),
            ),
          ] else if (snapshot.data!.isEmpty)
            const TheraEmptyState(
              title: 'لا توجد خدمات متاحة حاليًا',
              description: 'تظهر الخدمات هنا عند توفرها.',
            )
          else
            for (final services in snapshot.data!)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TheraDoctorCard(
                  doctor: Map<String, dynamic>.from(
                    services.first['doctor'] as Map,
                  ),
                  favorite: false,
                  onFavorite: null,
                  showFavoriteButton: false,
                  onOpen: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DoctorDetailsPage(
                        services: services,
                        patient: widget.patient,
                      ),
                    ),
                  ),
                ),
              ),
          if (snapshot.data?.isNotEmpty ?? false) ...[
            const SizedBox(height: 16),
            AccountButton(
              label: 'احجز في هذا المركز',
              onPressed: () => book(snapshot.data!),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'خدمات المركز'.tr(context),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final type in DiagnosticType.values)
            ListTile(
              key: ValueKey('facility_diagnostic_${type.apiType}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(type.icon, color: AppColors.cobalt),
              title: Text(type.title.tr(context)),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => DiagnosticDirectoryPage(
                    api: widget.api,
                    patient: widget.patient,
                    type: type,
                    facilityId: widget.facility['id'],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

class HomeUnavailablePage extends StatelessWidget {
  const HomeUnavailablePage({
    super.key,
    required this.title,
    required this.api,
    required this.patient,
    this.article = false,
  });
  final String title;
  final PatientApi api;
  final Map<String, dynamic> patient;
  final bool article;

  @override
  Widget build(BuildContext context) => TheraScaffold(
    appBar: AppBar(title: Text(title.tr(context))),
    body: ListView(
      children: [
        TheraEmptyState(
          icon: article
              ? Icons.menu_book_outlined
              : Icons.medical_services_outlined,
          title:
              (article
                      ? 'لا يوجد محتوى صحي منشور حاليًا'
                      : 'هذه الخدمة غير متاحة حاليًا')
                  .tr(context),
          description:
              (article
                      ? 'سيظهر المحتوى هنا بعد نشره.'
                      : 'يمكنك مراجعة الطلبات والنتائج والوصفات المتاحة في سجلك الصحي.')
                  .tr(context),
        ),
        if (!article)
          TheraButton(
            label: 'فتح السجل الصحي'.tr(context),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => PatientRecordsPage(api: api, patient: patient),
              ),
            ),
          ),
      ],
    ),
  );
}
