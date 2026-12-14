import "../../core/shared_widgets/thera_provider_placeholder.dart";
import 'package:flutter/material.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/theming/colors.dart';
import '../patient_account/booking_widgets.dart';
import '../patient_account/records.dart';
import 'diagnostic_requests.dart';

enum DiagnosticType {
  laboratory(
    'laboratory',
    'lab',
    'المختبرات',
    'ملف المختبر',
    Icons.science_outlined,
  ),
  radiology(
    'radiology',
    'radiology',
    'مراكز الأشعة',
    'ملف مركز الأشعة',
    Icons.document_scanner_outlined,
  );

  const DiagnosticType(
    this.apiType,
    this.recordKind,
    this.title,
    this.profileTitle,
    this.icon,
  );

  final String apiType, recordKind, title, profileTitle;
  final IconData icon;
}

class DiagnosticDirectoryPage extends StatefulWidget {
  const DiagnosticDirectoryPage({
    super.key,
    required this.api,
    required this.patient,
    required this.type,
    this.orderId,
    this.facilityId,
  });

  final PatientApi api;
  final Map<String, dynamic> patient;
  final int? orderId;
  final DiagnosticType type;
  final Object? facilityId;

  @override
  State<DiagnosticDirectoryPage> createState() =>
      _DiagnosticDirectoryPageState();
}

class _DiagnosticDirectoryPageState extends State<DiagnosticDirectoryPage> {
  late Map<String, dynamic> patient = widget.patient;
  List<Map<String, dynamic>> beneficiaries = [], departments = [];
  List<String> cities = [];
  String? city, error;
  int page = 1, lastPage = 1;
  bool busy = true;

  @override
  void initState() {
    super.initState();
    load();
    loadBeneficiaries();
  }

  Future<void> loadBeneficiaries() async {
    try {
      final response = await widget.api.request('GET', 'patients');
      if (!mounted) return;
      final available = (response['data'] as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      if (available.isEmpty) return;
      setState(() {
        beneficiaries = available;
        patient = available.firstWhere(
          (row) => row['public_id'] == patient['public_id'],
          orElse: () => available.first,
        );
      });
    } catch (_) {
      // The directory can still be browsed with the selected beneficiary.
    }
  }

  Future<void> load({int requestedPage = 1}) async {
    setState(() {
      busy = true;
      error = null;
      departments = [];
    });
    try {
      final query = Uri(
        queryParameters: {
          'type': widget.type.apiType,
          if (city != null) 'city': city,
          if (widget.facilityId != null) 'facility_id': '${widget.facilityId}',
          'page': '$requestedPage',
        },
      ).query;
      final response = await widget.api.request(
        'GET',
        'diagnostic-departments?$query',
      );
      if (!mounted) return;
      final meta = response['meta'] as Map;
      setState(() {
        departments = (response['data'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        cities = List<String>.from(meta['cities'] as List);
        page = (meta['current_page'] as num).toInt();
        lastPage = (meta['last_page'] as num).toInt();
      });
    } catch (exception) {
      if (mounted) {
        setState(() => error = exception.toString());
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> chooseCity() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('المدينة'.tr(context)),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text('كل المدن'.tr(context)),
          ),
          for (final name in cities)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: Text(name),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => city = selected.isEmpty ? null : selected);
    await load();
  }

  void openProfile(Map<String, dynamic> department) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _DiagnosticProfilePage(
          department: department,
          type: widget.type,
          orderId: widget.orderId,
          api: widget.api,
          patient: patient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: widget.type.title,
    busy: busy,
    error: error,
    onRetry: () => load(requestedPage: page),
    onRefresh: () => load(requestedPage: page),
    children: [
      BookingIdentity(
        patient: patient,
        profiles: beneficiaries,
        onChanged: beneficiaries.length > 1
            ? (profile) => setState(() => patient = profile)
            : null,
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.type.title.tr(context),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          TextButton(
            key: const ValueKey('diagnostics_city'),
            onPressed: busy || cities.isEmpty ? null : chooseCity,
            child: Text(city ?? 'المدينة'.tr(context)),
          ),
        ],
      ),
      if (!busy && error == null && departments.isEmpty)
        TheraEmptyState(
          title: 'لا توجد جهات متاحة'.tr(context),
          description: 'تظهر هنا الأقسام النشطة في المراكز المعتمدة.'.tr(
            context,
          ),
          icon: widget.type.icon,
        ),
      for (final department in departments)
        _DiagnosticCard(
          department: department,
          icon: widget.type.icon,
          onOpen: () => openProfile(department),
        ),
      if (!busy && error == null && lastPage > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: page > 1 ? () => load(requestedPage: page - 1) : null,
              child: Text('السابق'.tr(context)),
            ),
            Text('$page / $lastPage'),
            TextButton(
              onPressed: page < lastPage
                  ? () => load(requestedPage: page + 1)
                  : null,
              child: Text('التالي'.tr(context)),
            ),
          ],
        ),
      AccountButton(
        key: const ValueKey('diagnostics_records'),
        label: 'طلبات الفحص والنتائج',
        icon: 'file-text',
        secondary: true,
        onPressed: () =>
            _openDiagnosticRecords(context, widget.api, patient, widget.type),
      ),
    ],
  );
}

void _openDiagnosticRecords(
  BuildContext context,
  PatientApi api,
  Map<String, dynamic> patient,
  DiagnosticType type,
) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PatientRecordsPage(
        api: api,
        patient: patient,
        diagnosticKind: type.recordKind,
      ),
    ),
  );
}

class _DiagnosticProfilePage extends StatefulWidget {
  const _DiagnosticProfilePage({
    required this.department,
    required this.type,
    this.orderId,
    required this.api,
    required this.patient,
  });

  final Map<String, dynamic> department, patient;
  final int? orderId;
  final DiagnosticType type;
  final PatientApi api;

  @override
  State<_DiagnosticProfilePage> createState() => _DiagnosticProfilePageState();
}

class _DiagnosticProfilePageState extends State<_DiagnosticProfilePage> {
  List<Map<String, dynamic>> examinations = [];
  bool busy = true, acceptsInternalOrders = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.request(
        'GET',
        'diagnostic-departments/${widget.department['id']}/examinations',
      );
      if (!mounted) return;
      setState(() {
        examinations = (result['data'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        acceptsInternalOrders =
            result['meta']['accepts_internal_orders'] == true;
      });
    } catch (exception) {
      if (mounted) {
        setState(() {
          examinations = [];
          error = exception.toString();
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final address = widget.department['address'] as String? ?? '';
    final phone = widget.department['phone'] as String? ?? '';
    return TheraAccountPage(
      title: widget.type.profileTitle,
      busy: busy,
      error: error,
      onRetry: load,
      onRefresh: load,
      children: [
        _DiagnosticCard(department: widget.department, icon: widget.type.icon),
        if (address.isNotEmpty || phone.isNotEmpty)
          AccountCard(
            child: Column(
              children: [
                if (address.isNotEmpty) AccountValue('العنوان', address),
                if (phone.isNotEmpty) AccountValue('هاتف الاستقبال', phone),
              ],
            ),
          ),
        Text(
          'الفحوصات المتاحة'.tr(context),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (!busy && error == null && examinations.isEmpty)
          const AccountNote('لم تنشر الجهة فحوصات متاحة للطلب بعد.'),
        for (final exam in examinations)
          AccountLink(
            key: ValueKey('diagnostic_exam_${exam['id']}'),
            title: '${exam['name']}',
            subtitle: exam['requires_order'] == true
                ? 'يتطلب طلبًا طبيًا'
                : null,
            icon: widget.type == DiagnosticType.radiology
                ? 'scan-line'
                : 'file-text',
            onTap: busy
                ? null
                : () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DiagnosticExaminationPage(
                        api: widget.api,
                        patient: widget.patient,
                        department: widget.department,
                        exam: exam,
                        examinations: examinations,
                        recordKind: widget.type.recordKind,
                        orderId: widget.orderId,
                        acceptsInternalOrders: acceptsInternalOrders,
                      ),
                    ),
                  ),
          ),
        AccountButton(
          key: const ValueKey('diagnostics_records'),
          label: 'عرض طلبات الطبيب والنتائج',
          icon: 'file-text',
          secondary: true,
          onPressed: () => _openDiagnosticRecords(
            context,
            widget.api,
            widget.patient,
            widget.type,
          ),
        ),
      ],
    );
  }
}

class _DiagnosticCard extends StatelessWidget {
  const _DiagnosticCard({
    required this.department,
    required this.icon,
    this.onOpen,
  });
  final Map<String, dynamic> department;
  final IconData icon;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final facility = department['facility'] as Map;
    final photo = department['photo_url'] as String?;
    final placeholder = TheraProviderPlaceholder(
      kind: icon == DiagnosticType.radiology.icon ? "radiology" : "laboratory",
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: onOpen == null ? 200 : 160,
            child: photo == null || photo.isEmpty
                ? placeholder
                : Image.network(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => placeholder,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${department['name']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  [facility['name'], facility['city']]
                      .whereType<String>()
                      .where((value) => value.isNotEmpty)
                      .join(' · '),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
                if (onOpen != null) ...[
                  const SizedBox(height: 12),
                  AccountButton(
                    key: ValueKey('diagnostics_department_${department['id']}'),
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
