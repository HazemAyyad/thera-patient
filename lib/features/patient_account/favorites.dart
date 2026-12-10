import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_design_icon.dart';
import '../../core/shared_widgets/thera_doctor_card.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../doctor/view.dart';
import '../doctor_details/view.dart';

class PatientFavoritesPage extends StatefulWidget {
  const PatientFavoritesPage({
    super.key,
    required this.api,
    required this.patient,
  });
  final PatientApi api;
  final Map<String, dynamic> patient;
  @override
  State<PatientFavoritesPage> createState() => _PatientFavoritesPageState();
}

class _PatientFavoritesPageState extends State<PatientFavoritesPage> {
  List<dynamic> services = [];
  bool busy = false;
  String? error;
  int page = 1, lastPage = 1;
  @override
  void initState() {
    super.initState();
    load();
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
        'doctors?favorite_only=1&page=$page',
      );
      if (mounted) {
        setState(() {
          services = result['data'] as List;
          lastPage = (result['meta']?['last_page'] as num?)?.toInt() ?? 1;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(dynamic id) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.request('DELETE', 'favorites/$id');
      final result = await widget.api.request(
        'GET',
        'doctors?favorite_only=1&page=1',
      );
      if (mounted) {
        setState(() {
          services = result['data'] as List;
          page = 1;
          lastPage = (result['meta']?['last_page'] as num?)?.toInt() ?? 1;
        });
        TheraFeedback.success(
          context,
          message: 'تمت الإزالة من المفضلة'.tr(context),
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctors = <dynamic, List<Map<String, dynamic>>>{};
    for (final row in services) {
      doctors
          .putIfAbsent(row['doctor']['id'], () => [])
          .add(Map<String, dynamic>.from(row as Map));
    }
    return TheraAccountPage(
      title: 'المفضلة',
      busy: busy,
      error: error,
      onRetry: load,
      onRefresh: load,
      children: [
        for (final entry in doctors.entries)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 160,
                    child: TheraDoctorPortrait(
                      doctor: Map<String, dynamic>.from(
                        entry.value.first['doctor'] as Map,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const TheraDesignIcon('stethoscope', size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${entry.value.first['doctor']['name']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('favorite_remove_${entry.key}'),
                      tooltip: 'إزالة من المفضلة'.tr(context),
                      onPressed: busy ? null : () => remove(entry.key),
                      icon: const TheraDesignIcon('heart'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  entry.value
                      .map((row) => row['facility']?['name'] ?? '')
                      .toSet()
                      .join(' · '),
                  style: const TextStyle(
                    color: accountMuted,
                    fontSize: 12,
                    height: 1.8,
                  ),
                ),
                const SizedBox(height: 12),
                AccountButton(
                  label: 'عرض ملف الطبيب',
                  secondary: true,
                  onPressed: busy
                      ? null
                      : () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => DoctorDetailsPage(
                                services: entry.value,
                                patient: widget.patient,
                              ),
                            ),
                          );
                          if (mounted) load();
                        },
                ),
              ],
            ),
          ),
        if (!busy && services.isEmpty && error == null)
          const TheraEmptyState(
            title: 'ما في عناصر بالمفضلة',
            description: 'اضغط على القلب في ملف الطبيب لحفظه هون.',
            icon: Icons.favorite_border_rounded,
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
                        load();
                      },
                child: Text('السابق'.tr(context)),
              ),
              Text('$page / $lastPage'),
              TextButton(
                onPressed: busy || page >= lastPage
                    ? null
                    : () {
                        page++;
                        load();
                      },
                child: Text('التالي'.tr(context)),
              ),
            ],
          ),
        AccountButton(
          label: 'تصفّح الأطباء',
          secondary: true,
          onPressed: busy
              ? null
              : () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DoctorPage(patient: widget.patient),
                    ),
                  );
                  if (mounted) load();
                },
        ),
      ],
    );
  }
}
