import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/patient_strings.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/shared_widgets/thera_design_icon.dart';
import '../../../core/shared_widgets/thera_logo.dart';
import '../../../core/shared_widgets/thera_states.dart';
import '../../patient_account/favorites.dart';
import '../../patient_account/bookings.dart';
import '../../patient_account/engagement.dart';
import '../../patient_account/family.dart';
import '../../patient_account/records.dart';
import '../../patient_account/settings.dart';
import '../../register_pages/phone_verification/view.dart';
import 'widgets/health_information/view.dart';
import 'widgets/social_information/view.dart';
import 'widgets/special_information/view.dart';

const _profileBackground = Color(0xfff5f7ff);
const _profileInk = Color(0xff102047);
const _profileBlue = Color(0xff2354bd);
const _profileMuted = Color(0xff515f80);
const _profileLine = Color(0xffe0e5f4);
const _profileSoft = Color(0xffeaf0fe);

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> open(BuildContext context, Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  Future<void> logout(BuildContext context) async {
    final session = context.read<PatientSession>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تسجيل الخروج'.tr(context)),
        content: Text('هل تريد تسجيل الخروج من حسابك؟'.tr(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('تسجيل الخروج'.tr(context)),
          ),
        ],
      ),
    );
    if (confirmed == true) await session.logout();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<PatientSession>();
    final patient = session.patient;
    final name = patient['name']?.toString().trim() ?? '';
    final verified = patient['phone_verified_at'] != null;
    final busy = session.state.busy;
    final links = <(String, String, String, Widget)>[
      (
        'personal',
        'user-round',
        'المعلومات الشخصية',
        const SpecialInformationPage(),
      ),
      (
        'health',
        'heart-pulse',
        'المعلومات الصحية',
        const HealthInformationPage(),
      ),
      (
        'social',
        'users-round',
        'المعلومات الاجتماعية',
        const SocialInformationPage(),
      ),
      (
        'family',
        'users-round',
        'العائلة والتفويضات',
        PatientFamilyPage(api: session.api),
      ),
      (
        'consents',
        'shield-check',
        'مشاركة السجل',
        PatientRecordsPage(
          api: session.api,
          patient: patient,
          consentsOnly: true,
        ),
      ),
      (
        'appointments',
        'calendar-days',
        'مواعيدي',
        PatientBookingsPage(api: session.api, patient: patient, initialTab: 1),
      ),
      (
        'favorites',
        'heart',
        'المفضلة',
        PatientFavoritesPage(api: session.api, patient: patient),
      ),
      (
        'settings',
        'settings2',
        'الإعدادات والأمان',
        PatientSettingsPage(api: session.api),
      ),
    ];

    return Scaffold(
      backgroundColor: _profileBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              key: const PageStorageKey('account_scroll'),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TheraLogo(width: 31, height: 29),
                          SizedBox(width: 9),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'THERA',
                                style: TextStyle(
                                  fontSize: 19,
                                  height: 1.3,
                                  letterSpacing: 3,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xff263b9b),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'CARE · CONNECT',
                                style: TextStyle(
                                  fontSize: 9,
                                  height: 1.7,
                                  letterSpacing: 1,
                                  color: Color(0xff505b82),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton.outlined(
                        key: const ValueKey('account_notifications'),
                        tooltip: 'الإشعارات'.tr(context),
                        onPressed: busy
                            ? null
                            : () => open(
                                context,
                                PatientNotificationsPage(api: session.api),
                              ),
                        icon: const TheraDesignIcon(
                          'bell',
                          size: 19,
                          color: _profileInk,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: _profileLine),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _profileSoft,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Text(
                        name.isEmpty ? '' : name.characters.first,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _profileBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 20,
                              height: 1.6,
                              fontWeight: FontWeight.w800,
                              color: _profileInk,
                            ),
                          ),
                          Material(
                            color: _profileSoft,
                            borderRadius: BorderRadius.circular(7),
                            child: InkWell(
                              key: const ValueKey('account_phone_verification'),
                              borderRadius: BorderRadius.circular(7),
                              onTap: verified || busy
                                  ? null
                                  : () => open(
                                      context,
                                      const PhoneVerificationPage(
                                        completeRegistration: false,
                                      ),
                                    ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TheraDesignIcon(
                                      verified ? 'badge-check' : 'shield-check',
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      (verified
                                              ? 'الهاتف موثّق'
                                              : 'توثيق الهاتف')
                                          .tr(context),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        height: 1.6,
                                        color: _profileBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                if (busy) const LinearProgressIndicator(),
                if (session.state.error != null) ...[
                  TheraMessage(message: session.state.error!),
                  const SizedBox(height: 17),
                ],
                for (final link in links) ...[
                  _AccountRow(
                    id: link.$1,
                    icon: link.$2,
                    title: link.$3,
                    onTap: busy ? null : () => open(context, link.$4),
                  ),
                  const SizedBox(height: 17),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: OutlinedButton(
                    key: const ValueKey('account_logout'),
                    onPressed: busy ? null : () => logout(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xff25439b),
                      side: const BorderSide(color: Color(0xffd9e1f5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TheraDesignIcon(
                          'log-out',
                          size: 18,
                          color: Color(0xff25439b),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'تسجيل الخروج'.tr(context),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.id,
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final String id;
  final String icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      key: ValueKey('account_$id'),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _profileLine)),
        ),
        child: Row(
          children: [
            TheraDesignIcon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title.tr(context),
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.7,
                  color: _profileInk,
                ),
              ),
            ),
            const SizedBox(width: 12),
            TheraDesignIcon(
              Directionality.of(context) == TextDirection.rtl
                  ? 'chevron-left'
                  : 'chevron-right',
              size: 16,
              color: _profileMuted,
            ),
          ],
        ),
      ),
    ),
  );
}
