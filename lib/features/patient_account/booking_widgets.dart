import 'package:flutter/material.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_design_icon.dart';
import '../../core/shared_widgets/thera_states.dart';
import 'bookings.dart';

int dueAtBooking(Map<String, dynamic> service) {
  final price = (service['price_minor'] as num).toInt();
  final policy = service['payment_policy'] as Map? ?? {};
  if (policy['type'] == 'full') return price;
  if (policy['type'] == 'percentage') {
    return (price * ((policy['deposit_percent'] as num?)?.toInt() ?? 0) + 99) ~/
        100;
  }
  return 0;
}

class BookingProgress extends StatelessWidget {
  const BookingProgress(this.step, {super.key});
  final int step;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${'خطوة الحجز'.tr(context)} $step / 5',
    child: Row(
      children: [
        for (var i = 1; i <= 5; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step
                    ? const Color(0xff5850e8)
                    : const Color(0xffdfe4f8),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          if (i != 5) const SizedBox(width: 5),
        ],
      ],
    ),
  );
}

class BookingIdentity extends StatelessWidget {
  const BookingIdentity({
    super.key,
    required this.patient,
    this.profiles = const [],
    this.onChanged,
  });
  final Map<String, dynamic> patient;
  final List<Map<String, dynamic>> profiles;
  final ValueChanged<Map<String, dynamic>>? onChanged;
  @override
  Widget build(BuildContext context) {
    final options = profiles.isEmpty ? [patient] : profiles;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: accountLine),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const TheraDesignIcon('users-round', size: 17),
          const SizedBox(width: 9),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const ValueKey('booking_patient'),
                value: patient['public_id'] as String,
                isDense: true,
                isExpanded: true,
                style: const TextStyle(
                  fontFamily: 'Almarai',
                  fontSize: 12,
                  height: 1.6,
                  color: accountInk,
                ),
                dropdownColor: Colors.white,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: accountBlue,
                ),
                items: options
                    .map(
                      (p) => DropdownMenuItem<String>(
                        value: p['public_id'] as String,
                        child: Text('${p['name']}'),
                      ),
                    )
                    .toList(),
                selectedItemBuilder: (_) => options
                    .map(
                      (p) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${'المستفيد'.tr(context)}: ',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: accountMuted,
                                ),
                              ),
                              TextSpan(text: '${p['name']}'),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onChanged == null
                    ? null
                    : (id) {
                        if (id != null) {
                          onChanged!(
                            options.firstWhere((p) => p['public_id'] == id),
                          );
                        }
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BookingSummary extends StatelessWidget {
  const BookingSummary({
    super.key,
    this.service,
    this.appointment,
    this.date,
    this.time,
  });
  final Map<String, dynamic>? service, appointment;
  final DateTime? date;
  final String? time;
  @override
  Widget build(BuildContext context) {
    final data = appointment ?? service ?? {};
    return AccountCard(
      child: Column(
        children: [
          AccountValue('الطبيب', '${data['doctor']?['name'] ?? ''}'),
          AccountValue('المركز', '${data['facility']?['name'] ?? ''}'),
          if (data['service_name'] != null || data['name'] != null)
            AccountValue('الخدمة', '${data['service_name'] ?? data['name']}'),
          if (service?['duration_minutes'] != null)
            AccountValue(
              'المدة',
              '${service!['duration_minutes']} ${'دقيقة'.tr(context)}',
            ),
          if (data['starts_at'] != null)
            AccountValue('الموعد', accountDate(data['starts_at'], time: true))
          else if (date != null && time != null)
            AccountValue('الموعد', '${accountDate(date)} · $time'),
        ],
      ),
    );
  }
}

class BookingSchedule extends StatelessWidget {
  const BookingSchedule({
    super.key,
    required this.date,
    required this.slots,
    required this.time,
    required this.onDate,
    required this.onTime,
    this.loading = false,
    this.error,
    this.onRetry,
    this.disabled = false,
  });
  final DateTime date;
  final List<String> slots;
  final String? time, error;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<String> onTime;
  final VoidCallback? onRetry;
  final bool loading, disabled;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var first = date.subtract(const Duration(days: 2));
    if (first.isBefore(today)) first = today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                MaterialLocalizations.of(context).formatMonthYear(date),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('booking_calendar'),
              tooltip: 'اختيار تاريخ آخر'.tr(context),
              onPressed: disabled
                  ? null
                  : () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: date.isBefore(today) ? today : date,
                        firstDate: today,
                        lastDate: DateTime(
                          today.year + 1,
                          today.month,
                          today.day,
                        ),
                      );
                      if (selected != null && context.mounted) onDate(selected);
                    },
              icon: const Icon(
                Icons.calendar_month_outlined,
                size: 20,
                color: accountBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < 5; i++) ...[
              Expanded(
                child: _ScheduleChoice(
                  label: '${first.add(Duration(days: i)).day}',
                  tall: true,
                  selected: DateUtils.isSameDay(
                    date,
                    first.add(Duration(days: i)),
                  ),
                  onTap: disabled
                      ? null
                      : () => onDate(first.add(Duration(days: i))),
                ),
              ),
              if (i != 4) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'الأوقات المتاحة'.tr(context),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null) ...[
          TheraMessage(message: error!),
          TextButton(
            onPressed: onRetry,
            child: Text('إعادة المحاولة'.tr(context)),
          ),
        ] else if (slots.isEmpty)
          const AccountNote('ما فيه أوقات متاحة في هذا اليوم. اختار يوم ثاني.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in slots)
                SizedBox(
                  width: 112,
                  child: _ScheduleChoice(
                    key: ValueKey('booking_time_$slot'),
                    label: slot,
                    selected: time == slot,
                    onTap: disabled ? null : () => onTime(slot),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ScheduleChoice extends StatelessWidget {
  const _ScheduleChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tall = false,
  });
  final String label;
  final bool selected, tall;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: Size(0, tall ? 65 : 42),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      backgroundColor: selected
          ? (tall ? accountBlue : const Color(0xffeaf0fe))
          : Colors.white,
      foregroundColor: selected && tall
          ? Colors.white
          : selected
          ? accountBlue
          : accountInk,
      side: BorderSide(color: selected ? accountBlue : accountLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(
      label,
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontFamily: 'Almarai',
        fontSize: tall ? 19 : 12,
        fontWeight: tall ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
  );
}

class BookingTotals extends StatelessWidget {
  const BookingTotals({super.key, required this.service});
  final Map<String, dynamic> service;
  @override
  Widget build(BuildContext context) {
    final price = (service['price_minor'] as num).toInt(),
        due = dueAtBooking(service);
    final currency = service['currency'] as String;
    return AccountCard(
      child: Column(
        children: [
          AccountValue('قيمة الخدمة', bookingMoney(price, currency)),
          AccountValue('المطلوب عند الحجز', bookingMoney(due, currency)),
          AccountValue('المتبقي', bookingMoney(price - due, currency)),
          AccountValue(
            'موعد دفع المتبقي',
            service['payment_policy']?['remaining_timing'] == 'after_visit'
                ? 'بعد الزيارة'
                : 'قبل الزيارة',
          ),
        ],
      ),
    );
  }
}
