import 'package:flutter/material.dart';
import '../localization/patient_strings.dart';
import 'thera_design_icon.dart';

class TheraAppointmentTile extends StatelessWidget {
  const TheraAppointmentTile({
    super.key,
    required this.appointment,
    required this.statusLabel,
    required this.onTap,
  });
  final Map<String, dynamic> appointment;
  final String statusLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(
      appointment['starts_at']?.toString() ?? '',
    )?.toLocal();
    final formats = MaterialLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    const arabicMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    const englishMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final source = {
      'patient_app': 'حجز من التطبيق',
      'doctor': 'حجزه الطبيب',
      'facility': 'حجزه المركز',
    }[appointment['source']];
    final time = start == null
        ? 'غير محدد'.tr(context)
        : formats.formatTimeOfDay(
            TimeOfDay.fromDateTime(start),
            alwaysUse24HourFormat: true,
          );
    final facility = appointment['facility']?['name']?.toString() ?? '';
    final change = appointment['change'];
    final rescheduled =
        appointment['status'] == 'confirmed' &&
        change is Map &&
        change['kind'] == 'rescheduled';
    final warning = !['confirmed', 'completed'].contains(appointment['status']);
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xffd6d8f5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1, -.46),
              end: Alignment(1, .46),
              stops: [0, .6, 1],
              colors: [Colors.white, Colors.white, Color(0xfff0edff)],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 103),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 51,
                      constraints: const BoxConstraints(minHeight: 55),
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xffeeeaff),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            start == null
                                ? '—'
                                : formats.formatDecimal(start.day),
                            style: const TextStyle(
                              fontSize: 22,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: Color(0xff4b34a4),
                            ),
                          ),
                          Text(
                            start == null
                                ? ''
                                : (english
                                      ? englishMonths
                                      : arabicMonths)[start.month - 1],
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.3,
                              color: Color(0xff4b34a4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${appointment['doctor']?['name'] ?? ''}',
                            style: const TextStyle(
                              fontFamily: 'Almarai',
                              fontSize: 14,
                              height: 1.7,
                              fontWeight: FontWeight.w700,
                              color: Color(0xff102047),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$time${facility.isEmpty ? '' : ' · $facility'}',
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.65,
                              color: Color(0xff515f80),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _AppointmentBadge(statusLabel, warning: warning),
                              if (rescheduled)
                                _AppointmentBadge(
                                  'تغيّر الموعد'.tr(context),
                                  blue: true,
                                ),
                              if (source != null)
                                _AppointmentBadge(
                                  source.tr(context),
                                  blue: true,
                                ),
                              if (appointment['is_test'] == true)
                                _AppointmentBadge(
                                  'تجريبي'.tr(context),
                                  warning: true,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    TheraDesignIcon(
                      Directionality.of(context) == TextDirection.rtl
                          ? 'chevron-left'
                          : 'chevron-right',
                      size: 18,
                      color: const Color(0xff4051a0),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppointmentBadge extends StatelessWidget {
  const _AppointmentBadge(
    this.label, {
    this.warning = false,
    this.blue = false,
  });
  final String label;
  final bool warning, blue;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(7),
      color: blue
          ? const Color(0xffeaf0fe)
          : warning
          ? const Color(0xfffff4df)
          : const Color(0xffe8f7f1),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10,
        height: 1.6,
        color: blue
            ? const Color(0xff2354bd)
            : warning
            ? const Color(0xff8c651f)
            : const Color(0xff127968),
      ),
    ),
  );
}
