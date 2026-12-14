import 'package:flutter/material.dart';
import '../../core/shared_widgets/thera_appointment_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/thera_logo.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';
import '../lab/diagnostic_directory.dart';
import '../lab/diagnostic_requests.dart';
import '../patient_account/bookings.dart';
import '../patient_account/booking_flow.dart';
import '../patient_account/engagement.dart';
import '../patient_account/records.dart';
import '../pharmacy/pharmacy_requests.dart';
import '../save_my_life/view.dart';
import 'cubit.dart';
import 'home_destinations.dart';
import 'state.dart';

class HomeScreenPage extends StatelessWidget {
  const HomeScreenPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => HomeScreenCubit(),
    child: const _HomeContent(),
  );
}

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  late Map<String, dynamic> patient;
  bool openingEmergency = false;
  String? actionError;

  @override
  void initState() {
    super.initState();
    patient = Map.of(context.read<PatientSession>().patient);
    reload();
  }

  Future<void> reload() => context.read<HomeScreenCubit>().load(
    context.read<PatientSession>().api,
    patient['public_id'] as String,
  );

  Future<void> open(Widget page) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await reload();
  }

  Widget bookings() => PatientBookingsPage(
    api: context.read<PatientSession>().api,
    patient: patient,
    initialTab: 1,
  );

  Future<void> choosePatient() async {
    final selected = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => HomePatientPicker(
          api: context.read<PatientSession>().api,
          selectedId: patient['public_id'] as String,
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      patient = selected;
      actionError = null;
    });
    await reload();
  }

  Future<void> emergency() async {
    setState(() {
      openingEmergency = true;
      actionError = null;
    });
    try {
      final response = await context.read<PatientSession>().api.request(
        'GET',
        'patients/${patient['public_id']}/profile',
      );
      if (mounted) {
        await open(
          SaveMyLifePage(
            patient: Map<String, dynamic>.from(response['data'] as Map),
          ),
        );
      }
    } catch (exception) {
      if (mounted) setState(() => actionError = exception.toString());
    } finally {
      if (mounted) setState(() => openingEmergency = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<HomeScreenCubit, HomeScreenState>(
    builder: (context, state) {
      final home = context.read<HomeScreenCubit>();
      final api = context.read<PatientSession>().api;
      final appointment = home.appointment;
      final locale = Localizations.localeOf(context).languageCode;
      final services = [
        (
          "doctors",
          "الأطباء",
          Icons.person_search_outlined,
          const Color(0xffe0eeff),
          const Color(0xff274ab3),
        ),
        (
          'specialties',
          'التخصصات',
          Icons.medical_services_outlined,
          const Color(0xffe0eeff),
          const Color(0xff274ab3),
        ),
        (
          'facilities',
          'المراكز والعيادات',
          Icons.apartment_outlined,
          const Color(0xffeae5ff),
          const Color(0xff5940ae),
        ),
        (
          'labs',
          'المختبرات',
          Icons.science_outlined,
          const Color(0xffdff6ff),
          const Color(0xff096181),
        ),
        (
          'imaging',
          'الأشعة',
          Icons.document_scanner_outlined,
          const Color(0xffede8ff),
          const Color(0xff583ca8),
        ),
        (
          'pharmacies',
          'الصيدليات',
          Icons.medication_outlined,
          const Color(0xffe5f0ff),
          const Color(0xff2d4aa3),
        ),
        (
          'records',
          'سجلي الصحي',
          Icons.folder_shared_outlined,
          const Color(0xffddf3f7),
          const Color(0xff176477),
        ),
      ];
      void openService(String id, String title) {
        if (id == 'records') {
          open(PatientRecordsPage(api: api, patient: patient));
        } else if (id == 'labs' || id == 'imaging') {
          open(
            DiagnosticDirectoryPage(
              api: api,
              patient: patient,
              type: id == 'labs'
                  ? DiagnosticType.laboratory
                  : DiagnosticType.radiology,
            ),
          );
        } else if (id == 'pharmacies') {
          open(PatientPharmacyPage(api: api, patient: patient));
        } else if (id == "doctors") {
          open(PatientBookingFlowPage(api: api, patient: patient));
        } else if (id == 'specialties' || id == 'facilities') {
          open(
            HomeDirectoryPage(
              api: api,
              patient: patient,
              facilities: id == 'facilities',
            ),
          );
        } else {
          open(HomeUnavailablePage(title: title, api: api, patient: patient));
        }
      }

      return TheraScaffold(
        body: RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.only(top: 10, bottom: AppSpacing.xl),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TheraLogo(width: 25, height: 24),
                      SizedBox(width: 5),
                      Text(
                        'THERA',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 15,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                          color: Color(0xff263b9b),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: const ValueKey('home_patient_picker'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: home.busy || openingEmergency
                            ? null
                            : choosePatient,
                        child: Padding(
                          padding: const EdgeInsets.all(9),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'المستفيد'.tr(context),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    Text(
                                      '${patient['name']}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                size: 20,
                                color: AppColors.cobalt,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.outlined(
                    key: const ValueKey('home_notifications'),
                    tooltip: 'الإشعارات'.tr(context),
                    onPressed: () => open(PatientNotificationsPage(api: api)),
                    icon: const Icon(Icons.notifications_none_rounded),
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${'أهلًا،'.tr(context)} ${patient['name']}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الموعد القادم'.tr(context),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () => open(bookings()),
                    child: Text(
                      'كل المواعيد'.tr(context),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (home.busy)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (home.error != null) ...[
                TheraMessage(message: home.error!),
                TextButton(
                  onPressed: reload,
                  child: Text('إعادة المحاولة'.tr(context)),
                ),
              ] else if (appointment == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ما عندك موعد قادم'.tr(context),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextButton(
                          onPressed: () => open(
                            PatientBookingFlowPage(
                              api: context.read<PatientSession>().api,
                              patient: patient,
                            ),
                          ),
                          child: Text('احجز موعدًا'.tr(context)),
                        ),
                      ],
                    ),
                  ),
                )
              else
                _AppointmentCard(
                  appointment: appointment,
                  locale: locale,
                  onTap: () => open(
                    AppointmentPage(
                      api: api,
                      patient: patient,
                      initial: appointment,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 132,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/home-care.webp',
                        fit: BoxFit.cover,
                        alignment: const Alignment(-0.3, -0.3),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.centerStart,
                            end: AlignmentDirectional.centerEnd,
                            colors: [
                              Color(0xff11194f),
                              Color(0xe6172464),
                              Color(0x20192e83),
                            ],
                            stops: [0.13, 0.45, 1],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'بدك تحجز موعد؟'.tr(context),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              FilledButton.icon(
                                key: const ValueKey('home_book_visit'),
                                onPressed: () => open(
                                  PatientBookingFlowPage(
                                    api: context.read<PatientSession>().api,
                                    patient: patient,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  'احجز موعدًا'.tr(context),
                                  style: const TextStyle(fontSize: 12),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.navy,
                                  minimumSize: const Size(0, 44),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'الخدمات الصحية'.tr(context),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: services
                      .map(
                        (service) => SizedBox(
                          width: (constraints.maxWidth - 18) / 3,
                          child: Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: AppColors.line),
                            ),
                            child: InkWell(
                              key: ValueKey('home_${service.$1}'),
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => openService(service.$1, service.$2),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 10,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: service.$4,
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Icon(
                                        service.$3,
                                        color: service.$5,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      service.$2.tr(context),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _HomeLink(
                icon: Icons.checklist_rounded,
                title: 'طلباتي',
                subtitle: 'طلبات المختبر والأشعة والصيدلية',
                onTap: () => open(
                  PatientDiagnosticRequestsPage(api: api, patient: patient),
                ),
              ),
              _HomeLink(
                icon: Icons.medication_outlined,
                title: 'أدويتي',
                subtitle: 'متابعة الأدوية والتذكيرات',
                onTap: () =>
                    open(PatientRemindersPage(api: api, patient: patient)),
              ),
              _HomeLink(
                icon: Icons.menu_book_outlined,
                title: 'نصيحة اليوم',
                onTap: () => open(
                  HomeUnavailablePage(
                    title: 'نصيحة اليوم',
                    api: api,
                    patient: patient,
                    article: true,
                  ),
                ),
              ),
              _HomeLink(
                icon: Icons.monitor_heart_outlined,
                title: 'أنقذ حياتي',
                onTap: openingEmergency ? null : emergency,
              ),
              if (openingEmergency) const LinearProgressIndicator(),
              if (actionError != null) TheraMessage(message: actionError!),
            ],
          ),
        ),
      );
    },
  );
}

class _HomeLink extends StatelessWidget {
  const _HomeLink({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
    leading: Icon(icon, color: AppColors.cobalt, size: 22),
    title: Text(
      title.tr(context),
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
    subtitle: subtitle == null
        ? null
        : Text(
            subtitle!.tr(context),
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
    trailing: Icon(
      Directionality.of(context) == TextDirection.rtl
          ? Icons.chevron_left
          : Icons.chevron_right,
      size: 20,
    ),
    onTap: onTap,
  );
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.locale,
    required this.onTap,
  });
  final Map<String, dynamic> appointment;
  final String locale;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TheraAppointmentTile(
    key: const ValueKey('home_next_appointment'),
    appointment: appointment,
    statusLabel: bookingDisplayState(appointment).tr(context),
    onTap: onTap,
  );
}
