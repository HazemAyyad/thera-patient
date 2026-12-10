import 'package:flutter/material.dart';
import '../localization/patient_strings.dart';
import 'thera_account_page.dart';
import 'thera_design_icon.dart';

class TheraDoctorPortrait extends StatelessWidget {
  const TheraDoctorPortrait({
    super.key,
    required this.doctor,
    this.fit = BoxFit.cover,
  });
  final Map<String, dynamic> doctor;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final url = doctor['photo_url'] as String?;
    Widget fallback() => ColoredBox(
      color: const Color(0xffeaf0fe),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TheraDesignIcon('user-round', size: 48),
            const SizedBox(height: 8),
            Text(
              'صورة الطبيب غير متاحة'.tr(context),
              style: const TextStyle(fontSize: 11, color: accountMuted),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: '${'صورة الطبيب'.tr(context)} ${doctor['name'] ?? ''}',
      image: true,
      child: url != null && url.isNotEmpty
          ? Image.network(
              url,
              fit: fit,
              alignment: const Alignment(-1, -0.28),
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) => fallback(),
            )
          : doctor['is_demo'] == true
          ? Image.asset(
              'assets/images/reference-doctor.webp',
              fit: fit,
              alignment: const Alignment(-1, -0.28),
              width: double.infinity,
              height: double.infinity,
            )
          : fallback(),
    );
  }
}

class TheraDoctorCard extends StatelessWidget {
  const TheraDoctorCard({
    super.key,
    required this.doctor,
    required this.favorite,
    required this.onFavorite,
    required this.onOpen,
    this.openKey,
    this.favoriteKey,
    this.coverHeight = 160,
    this.showOpenButton = true,
    this.showFavoriteButton = true,
  });
  final Map<String, dynamic> doctor;
  final bool favorite;
  final VoidCallback? onFavorite, onOpen;
  final Key? openKey;
  final Key? favoriteKey;
  final double coverHeight;
  final bool showOpenButton;
  final bool showFavoriteButton;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: accountLine),
      borderRadius: BorderRadius.circular(21),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08243782),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: coverHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              TheraDoctorPortrait(doctor: doctor),
              if (showFavoriteButton)
                PositionedDirectional(
                  top: 12,
                  end: 12,
                  child: IconButton(
                    key:
                        favoriteKey ??
                        ValueKey('doctor_favorite_${doctor['id']}'),
                    tooltip: (favorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة')
                        .tr(context),
                    onPressed: onFavorite,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: accountLine),
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: favorite
                        ? const Icon(
                            Icons.favorite,
                            color: accountBlue,
                            size: 21,
                          )
                        : const TheraDesignIcon('heart', size: 21),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${doctor['name']}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.7,
                ),
              ),
              if (doctor['professional_title'] != null)
                Text(
                  '${doctor['professional_title']}',
                  style: const TextStyle(
                    color: accountMuted,
                    fontSize: 12,
                    height: 1.7,
                  ),
                ),
              if (doctor['patient_rating'] != null &&
                  (doctor['published_reviews_count'] as num? ?? 0) > 0) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xfffff8eb),
                      border: Border.all(color: const Color(0xffffe4b5)),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TheraDesignIcon(
                          'star',
                          color: Color(0xff9c6c15),
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${doctor['patient_rating']} | ${doctor['published_reviews_count']} ${'مراجعة'.tr(context)}',
                          style: const TextStyle(
                            color: Color(0xff80550e),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (showOpenButton) ...[
                const SizedBox(height: 16),
                AccountButton(
                  key: openKey,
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
