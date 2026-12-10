import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/patient_strings.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/shared_widgets/thera_account_page.dart';
import '../../../core/shared_widgets/thera_doctor_card.dart';
import '../../../core/shared_widgets/thera_logo.dart';
import '../../../core/shared_widgets/thera_scaffold.dart';
import '../../../core/shared_widgets/thera_states.dart';
import '../../../core/theming/colors.dart';
import '../../doctor_details/view.dart';
import '../../home_screen/home_destinations.dart';
import '../../patient_account/engagement.dart';
import 'cubit.dart';
import 'state.dart';

enum _ResultType { all, doctors, facilities }

typedef _Filters = ({String? city, int? specialty, _ResultType type});

Future<T?> _open<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final query = TextEditingController();
  _Filters filters = (city: null, specialty: null, type: _ResultType.all);

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void search([_ResultType? type]) {
    FocusScope.of(context).unfocus();
    _open<void>(
      context,
      _SearchResults(
        query: query.text.trim(),
        filters: (
          city: filters.city,
          specialty: filters.specialty,
          type: type ?? filters.type,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return TheraScaffold(
      body: ListView(
        key: const ValueKey('patient_search_screen'),
        padding: const EdgeInsets.symmetric(vertical: 14),
        children: [
          Row(
            children: [
              const TheraLogo(width: 28, height: 28),
              const SizedBox(width: 8),
              const Text(
                'THERA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: AppColors.navy,
                ),
              ),
              const Spacer(),
              IconButton.outlined(
                tooltip: 'الإشعارات'.tr(context),
                onPressed: () => _open<void>(
                  context,
                  PatientNotificationsPage(api: session.api),
                ),
                icon: const Icon(Icons.notifications_none),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'ابحث باسم طبيب أو جهة أو خدمة'.tr(context),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('patient_search_input'),
            controller: query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => search(),
            decoration: InputDecoration(
              hintText: 'طبيب، مركز، مختبر...'.tr(context),
            ),
          ),
          const SizedBox(height: 12),
          AccountButton(
            key: const ValueKey('patient_search_submit'),
            label: 'بحث',
            icon: 'search',
            onPressed: search,
          ),
          const SizedBox(height: 12),
          _SearchLink(
            icon: Icons.tune,
            title: 'خيارات التصفية',
            onTap: () async {
              final selected = await _open<_Filters>(
                context,
                _SearchFilters(initial: filters),
              );
              if (!mounted || selected == null) return;
              setState(() => filters = selected);
              search();
            },
          ),
          const SizedBox(height: 12),
          Text(
            'تصفّح حسب الجهة'.tr(context),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final (title, icon, type) in [
            ('الأطباء', Icons.medical_services_outlined, _ResultType.doctors),
            ('المراكز والعيادات', Icons.apartment, _ResultType.facilities),
            ('المختبرات', Icons.science_outlined, null),
            ('الأشعة', Icons.document_scanner_outlined, null),
            ('الصيدليات', Icons.medication_outlined, null),
          ])
            _SearchLink(
              title: title,
              icon: icon,
              onTap: () => type != null
                  ? search(type)
                  : _open<void>(
                      context,
                      HomeUnavailablePage(
                        title: title,
                        api: session.api,
                        patient: session.patient,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _SearchLink extends StatelessWidget {
  const _SearchLink({
    required this.title,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.cobalt),
        title: Text(title.tr(context)),
        trailing: Icon(
          Directionality.of(context) == TextDirection.rtl
              ? Icons.chevron_left
              : Icons.chevron_right,
        ),
        onTap: onTap,
      ),
      const Divider(height: 1, color: AppColors.line),
    ],
  );
}

class _SearchResults extends StatefulWidget {
  const _SearchResults({required this.query, required this.filters});
  final String query;
  final _Filters filters;

  @override
  State<_SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<_SearchResults> {
  late final SearchCubit cubit = SearchCubit()
    ..search.text = widget.query
    ..selectedGender = widget.filters.city
    ..specialtyId = widget.filters.specialty
    ..load(context.read<PatientSession>().api);
  late var type = widget.filters.type;

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SearchCubit, SearchState>(
    bloc: cubit,
    builder: (context, _) {
      final doctors = <Object?, List<Map<String, dynamic>>>{};
      final facilities = <Object?, List<Map<String, dynamic>>>{};
      for (final row in cubit.services) {
        final service = Map<String, dynamic>.from(row as Map);
        final doctor = service['doctor'] as Map?;
        final facility = service['facility'] as Map?;
        if (doctor != null) {
          doctors.putIfAbsent(doctor['id'], () => []).add(service);
        }
        if (facility != null) {
          facilities.putIfAbsent(facility['id'], () => []).add(service);
        }
      }
      return TheraScaffold(
        appBar: AppBar(title: Text('نتائج البحث'.tr(context))),
        body: ListView(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'نتائج البحث'.tr(context),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: cubit.busy
                      ? null
                      : () async {
                          final filters = await _open<_Filters>(
                            context,
                            _SearchFilters(
                              initial: (
                                city: cubit.selectedGender,
                                specialty: cubit.specialtyId,
                                type: type,
                              ),
                            ),
                          );
                          if (!mounted || filters == null) return;
                          setState(() => type = filters.type);
                          cubit.specialtyId = filters.specialty;
                          cubit.onChanged(filters.city);
                        },
                  child: Text('تصفية'.tr(context)),
                ),
              ],
            ),
            if (widget.query.isNotEmpty || cubit.selectedGender != null)
              Text(
                [widget.query, cubit.selectedGender]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' · '),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: [
                for (final (value, label) in [
                  (_ResultType.all, 'الكل'),
                  (_ResultType.doctors, 'أطباء'),
                  (_ResultType.facilities, 'منشآت'),
                ])
                  ChoiceChip(
                    label: Text(label.tr(context)),
                    selected: type == value,
                    onSelected: (_) => setState(() => type = value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (cubit.busy)
              const Center(child: CircularProgressIndicator())
            else if (cubit.error != null) ...[
              TheraMessage(message: cubit.error!),
              TextButton(
                onPressed: () => cubit.load(context.read<PatientSession>().api),
                child: Text('إعادة المحاولة'.tr(context)),
              ),
            ] else ...[
              if ((type == _ResultType.facilities || doctors.isEmpty) &&
                  (type == _ResultType.doctors || facilities.isEmpty))
                const TheraEmptyState(
                  title: 'لا توجد نتائج',
                  description: 'جرّب اسمًا آخر أو غيّر المدينة المحددة.',
                ),
              if (type != _ResultType.facilities)
                for (final services in doctors.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _DoctorResult(
                      key: ValueKey(services.first['doctor']['id']),
                      services: services,
                      favoriteIds: cubit.favoriteIds,
                    ),
                  ),
              if (type != _ResultType.doctors)
                for (final services in facilities.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: HomeFacilityCard(
                      facility: Map<String, dynamic>.from(
                        services.first['facility'] as Map,
                      ),
                      onOpen: () {
                        final session = context.read<PatientSession>();
                        _open<void>(
                          context,
                          HomeFacilityPage(
                            facility: Map<String, dynamic>.from(
                              services.first['facility'] as Map,
                            ),
                            api: session.api,
                            patient: session.patient,
                          ),
                        );
                      },
                    ),
                  ),
            ],
          ],
        ),
      );
    },
  );
}

class _DoctorResult extends StatefulWidget {
  const _DoctorResult({
    super.key,
    required this.services,
    required this.favoriteIds,
  });
  final List<Map<String, dynamic>> services;
  final Set<Object?>? favoriteIds;

  @override
  State<_DoctorResult> createState() => _DoctorResultState();
}

class _DoctorResultState extends State<_DoctorResult> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final doctor = Map<String, dynamic>.from(
      widget.services.first['doctor'] as Map,
    );
    final favoriteIds = widget.favoriteIds;
    final id = doctor['id'];
    final favorite = favoriteIds?.contains(id) ?? false;
    return TheraDoctorCard(
      doctor: doctor,
      favorite: favorite,
      openKey: ValueKey('search_doctor_${doctor['id']}'),
      onOpen: () =>
          _open<void>(context, DoctorDetailsPage(services: widget.services)),
      onFavorite: busy || favoriteIds == null
          ? null
          : () async {
              setState(() => busy = true);
              try {
                await context.read<PatientSession>().api.request(
                  favorite ? 'DELETE' : 'PUT',
                  'favorites/${doctor['id']}',
                );
                if (mounted) {
                  setState(() {
                    if (favorite) {
                      favoriteIds.remove(id);
                    } else {
                      favoriteIds.add(id);
                    }
                  });
                }
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(error.toString())));
                }
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
    );
  }
}

class _SearchFilters extends StatefulWidget {
  const _SearchFilters({required this.initial});
  final _Filters initial;

  @override
  State<_SearchFilters> createState() => _SearchFiltersState();
}

class _SearchFiltersState extends State<_SearchFilters> {
  late String city = widget.initial.city ?? '';
  late int specialty = widget.initial.specialty ?? 0;
  late _ResultType type = widget.initial.type;
  late Future<Map<String, dynamic>> filters = context
      .read<PatientSession>()
      .api
      .request('GET', 'doctor-filters');

  @override
  Widget build(BuildContext context) => TheraScaffold(
    appBar: AppBar(title: Text('تصفية النتائج'.tr(context))),
    body: FutureBuilder(
      future: filters,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListView(
            children: [
              TheraMessage(message: snapshot.error.toString()),
              TextButton(
                onPressed: () => setState(
                  () => filters = context.read<PatientSession>().api.request(
                    'GET',
                    'doctor-filters',
                  ),
                ),
                child: Text('إعادة المحاولة'.tr(context)),
              ),
            ],
          );
        }
        final cities = {
          if (city.isNotEmpty) city,
          ...(snapshot.data?['data']['cities'] as List).map(
            (value) => value.toString(),
          ),
        }..remove('');
        return ListView(
          children: [
            DropdownButtonFormField<String>(
              key: const ValueKey('patient_search_city'),
              initialValue: city,
              decoration: InputDecoration(labelText: 'المدينة'.tr(context)),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text('كل المدن'.tr(context)),
                ),
                for (final name in cities)
                  DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: (value) => setState(() => city = value ?? ''),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<_ResultType>(
              initialValue: type,
              decoration: InputDecoration(labelText: 'نوع الجهة'.tr(context)),
              items: [
                for (final (value, label) in [
                  (_ResultType.all, 'الكل'),
                  (_ResultType.doctors, 'أطباء'),
                  (_ResultType.facilities, 'منشآت'),
                ])
                  DropdownMenuItem(
                    value: value,
                    child: Text(label.tr(context)),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => type = value ?? _ResultType.all),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: specialty,
              decoration: InputDecoration(labelText: 'التخصص'.tr(context)),
              items: [
                DropdownMenuItem(
                  value: 0,
                  child: Text('كل التخصصات'.tr(context)),
                ),
                for (final item
                    in snapshot.data?['data']['specialties'] as List? ?? [])
                  DropdownMenuItem<int>(
                    value: (item['id'] as num).toInt(),
                    child: Text(
                      '${item[Localizations.localeOf(context).languageCode == 'en' ? 'name_en' : 'name_ar']}',
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => specialty = value ?? 0),
            ),
            const SizedBox(height: 16),
            AccountButton(
              label: 'عرض النتائج',
              onPressed: () => Navigator.pop(context, (
                city: city.isEmpty ? null : city,
                specialty: specialty == 0 ? null : specialty,
                type: type,
              )),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('العودة للبحث'.tr(context)),
            ),
          ],
        );
      },
    ),
  );
}
