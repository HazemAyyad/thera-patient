import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/container_of_doctor_details.dart';
import '../../core/shared_widgets/grey_container.dart';
import '../../core/theming/styles.dart';
import '../../core/theming/colors.dart';
import '../../core/localization/patient_strings.dart';
import '../patient_account/bookings.dart';
import 'widgets/book_appointment_container.dart';

class DoctorDetailsPage extends StatefulWidget {
  const DoctorDetailsPage({super.key, this.services = const [], this.patient});
  final List<Map<String, dynamic>> services;
  final Map<String, dynamic>? patient;
  @override
  State<DoctorDetailsPage> createState() => _DoctorDetailsPageState();
}

class _DoctorDetailsPageState extends State<DoctorDetailsPage> {
  bool busy = false, favorite = false;
  String? error;
  PatientBookingAction? booking;
  @override
  void initState() {
    super.initState();
    loadFavorite();
  }

  Future<void> loadFavorite() async {
    if (widget.services.isEmpty) return;
    try {
      final rows =
          (await context.read<PatientSession>().api.request(
                'GET',
                'favorites',
              ))['data']
              as List;
      if (mounted) {
        setState(
          () => favorite = rows.any(
            (row) => row['doctor_id'] == widget.services.first['doctor']['id'],
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> act(Future<void> Function() action) async {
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

  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    final doctor = widget.services.isEmpty
        ? <String, dynamic>{}
        : widget.services.first['doctor'] as Map;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PatientText(
                    'تفاصيل الطبيب',
                    style: TextStyles.font20Weight700Black,
                  ),
                  SizedBox(width: 7.55.w),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: SvgPicture.asset(
                      'assets/svgs/weui_arrow-filled (1).svg',
                      width: 13.5.w,
                      height: 27.h,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 32.h),
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                PatientText(
                  error!,
                  style: const TextStyle(color: AppColors.redColor),
                ),
              ContainerOfDoctorDetails(
                name: doctor['name'] as String? ?? '',
                buttonText: doctor['professional_title'] as String? ?? '',
                phoneNumber: widget.services.isEmpty
                    ? ''
                    : bookingMoney(
                        widget.services.first['price_minor'],
                        widget.services.first['currency'] as String,
                      ),
                isFavorite: favorite,
                portrait: Container(
                  width: 164.w,
                  height: 195.h,
                  color: AppColors.babyBlueColor,
                  child: const Icon(
                    Icons.person_outline,
                    size: 64,
                    color: AppColors.blueColor,
                  ),
                ),
                addFavorite: busy || widget.services.isEmpty
                    ? null
                    : () => act(() async {
                        await session.api.request(
                          favorite ? 'DELETE' : 'PUT',
                          'favorites/${doctor['id']}',
                        );
                        if (mounted) setState(() => favorite = !favorite);
                      }),
              ),
              SizedBox(height: 32.h),
              Row(
                children: [
                  GreyContainer(
                    text: 'التقييم'.tr(context),
                    number: doctor['patient_rating']?.toString() ?? '—',
                    iconUrl: 'assets/svgs/flat-color-icons_like.svg',
                    iconHeight: 17.w,
                    iconWidth: 17.w,
                  ),
                  SizedBox(width: 16.w),
                  GreyContainer(
                    text: 'عدد التقييمات'.tr(context),
                    number:
                        doctor['published_reviews_count']?.toString() ?? '0',
                    iconUrl: 'assets/svgs/gridicons_user (1).svg',
                    iconHeight: 18.w,
                    iconWidth: 18.w,
                  ),
                  SizedBox(width: 16.w),
                  GreyContainer(
                    text: 'الخبرة'.tr(context),
                    number: doctor['years_experience']?.toString() ?? '—',
                    iconUrl: 'assets/svgs/Group 34977.svg',
                    iconHeight: 16.w,
                    iconWidth: 16.w,
                  ),
                ],
              ),
              SizedBox(height: 32.h),
              if (doctor['professional_bio'] != null)
                Text(
                  doctor['professional_bio'] as String,
                  textAlign: TextAlign.end,
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PatientText(
                    'أماكن التواجد والدوام',
                    style: TextStyles.font17Weight700Blue,
                  ),
                  SizedBox(width: 8.w),
                  SvgPicture.asset(
                    'assets/svgs/proicons_location (1).svg',
                    width: 20.w,
                    height: 20.w,
                  ),
                ],
              ),
              SizedBox(height: 24.h),
              for (final service in widget.services) ...[
                BookAppointmentContainer(
                  disabled: busy,
                  text: '${service['facility']['name']}',
                  cityText:
                      '${service['name']} — ${service['facility']['city']}',
                  onBook: busy
                      ? null
                      : () => act(() async {
                          booking ??= PatientBookingAction(
                            session.api,
                            widget.patient ?? session.patient,
                          );
                          final result = await booking!.book(context, service);
                          if (result != null && context.mounted) {
                            await Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => AppointmentPage(
                                  api: session.api,
                                  patient: widget.patient ?? session.patient,
                                  initial: result,
                                ),
                              ),
                            );
                          }
                        }),
                ),
                SizedBox(height: 24.h),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
