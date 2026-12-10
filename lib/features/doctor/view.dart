import 'package:dr_hakeem/core/shared_widgets/thera_doctor_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/routing/page_router.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/custom_text_form_feild.dart';
import '../../core/shared_widgets/custom_no_color_with_icon_in_end.dart';
import '../../core/shared_widgets/dropDownButton.dart';
import '../../core/theming/styles.dart';
import '../../core/theming/colors.dart';
import '../../core/localization/patient_strings.dart';
import '../bottom_navigation_bar/search/widgets/name_and_image_of_doctor.dart';
import '../doctor_details/view.dart';

class DoctorPage extends StatefulWidget {
  const DoctorPage({
    super.key,
    this.searchTab = false,
    this.patient,
    this.initialSpecialty,
    this.favoritesOnly = false,
  });
  final bool searchTab;
  final Map<String, dynamic>? patient;
  final int? initialSpecialty;
  final bool favoritesOnly;
  @override
  State<DoctorPage> createState() => _DoctorPageState();
}

class _DoctorPageState extends State<DoctorPage> {
  final search = TextEditingController();
  List<dynamic> services = [], cities = [], specialties = [];
  String? city, error;
  int? specialty;
  int page = 1, lastPage = 1;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    specialty = widget.initialSpecialty;
    load(filters: true);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool filters = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final api = context.read<PatientSession>().api;
      final result = await api.request(
        'GET',
        'doctors?q=${Uri.encodeQueryComponent(search.text.trim())}&page=$page${widget.favoritesOnly ? '&favorite_only=1' : ''}${city == null ? '' : '&city=${Uri.encodeQueryComponent(city!)}'}${specialty == null ? '' : '&specialty_id=$specialty'}',
      );
      final options = filters
          ? (await api.request('GET', 'doctor-filters'))['data'] as Map
          : null;
      if (mounted) {
        setState(() {
          services = result['data'] as List;
          lastPage = (result['meta']['last_page'] as num).toInt();
          if (options != null) {
            cities = options['cities'] as List;
            specialties = options['specialties'] as List;
          }
        });
      }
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
    final groups = <int, List<Map<String, dynamic>>>{};
    for (final service in services) {
      groups
          .putIfAbsent((service['doctor']['id'] as num).toInt(), () => [])
          .add(Map<String, dynamic>.from(service as Map));
    }
    final doctors = groups.values.toList();
    Widget card(List<Map<String, dynamic>> group) {
      final doctor = group.first['doctor'] as Map;
      return InkWell(
        onTap: () => MagicRouter.navigateTo(
          DoctorDetailsPage(services: group, patient: widget.patient),
        ),
        child: NameAndImageOfDoctor(
          textName: doctor['name'] as String,
          textSpecialty: doctor['professional_title'] as String? ?? '',
          portrait: SizedBox(
            width: 164.w,
            height: 184.h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: TheraDoctorPortrait(
                doctor: Map<String, dynamic>.from(doctor),
              ),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 108.w,
                        height: 32.h,
                        child: DropdownButtonWidget(
                          radius: 24.sp,
                          hint: 'كل المدن'.tr(context),
                          selectedGender: city,
                          items: [
                            DropdownMenuItem<String>(
                              value: '',
                              child: PatientText('كل المدن'),
                            ),
                            for (final value in cities)
                              DropdownMenuItem<String>(
                                value: value.toString(),
                                child: Text(value.toString()),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (value) {
                                  setState(
                                    () => city = value == '' ? null : value,
                                  );
                                  page = 1;
                                  load();
                                },
                        ),
                      ),
                      SizedBox(width: 10.w),
                      PatientText(
                        'المدينة',
                        style: TextStyles.font13Weight400LightenGrey,
                      ),
                    ],
                  ),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: PatientText(
                            widget.favoritesOnly
                                ? 'المفضلة'
                                : widget.searchTab
                                ? 'البحث'
                                : 'قائمة الأطباء',
                            style: TextStyles.font20Weight700Black,
                          ),
                        ),
                        if (!widget.searchTab) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            child: SvgPicture.asset(
                              'assets/svgs/weui_arrow-filled (1).svg',
                              width: 13.5.w,
                              height: 27.h,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
              CustomTextFormFeild(
                controller: search,
                hint: 'أبحث عن الخدمة المناسبة لك'.tr(context),
                fillColor: AppColors.whiteColor,
                onFieldSubmitted: (_) {
                  page = 1;
                  load();
                },
                suffixIcon: IconButton(
                  onPressed: busy
                      ? null
                      : () {
                          page = 1;
                          load();
                        },
                  icon: SvgPicture.asset('assets/svgs/Group 34955.svg'),
                ),
                prefixIcon: Padding(
                  padding: EdgeInsets.all(8.sp),
                  child: SvgPicture.asset(
                    'assets/svgs/maki_doctor.svg',
                    width: 24,
                    height: 24,
                  ),
                ),
              ),
              SizedBox(height: 21.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  children: [
                    CustomNoColorWithIconInEnd(
                      text: 'كل التخصصات'.tr(context),
                      width: 105.w,
                      height: 38.h,
                      onPressed: busy
                          ? null
                          : () {
                              specialty = null;
                              page = 1;
                              load();
                            },
                    ),
                    for (final item in specialties) ...[
                      SizedBox(width: 8.w),
                      CustomNoColorWithIconInEnd(
                        text:
                            (Localizations.localeOf(context).languageCode ==
                                        'en'
                                    ? item['name_en']
                                    : item['name_ar'])
                                as String,
                        width: 130.w,
                        height: 38.h,
                        onPressed: busy
                            ? null
                            : () {
                                specialty = (item['id'] as num).toInt();
                                page = 1;
                                load();
                              },
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                PatientText(
                  error!,
                  style: const TextStyle(color: AppColors.redColor),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: PatientText(
                  'أفضل الأطباء',
                  style: TextStyles.font15Weight700Black,
                ),
              ),
              SizedBox(height: 16.h),
              if (!busy && doctors.isEmpty)
                const PatientText('لا توجد خدمات متاحة مطابقة للبحث'),
              for (var i = 0; i < doctors.length; i += 2) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: card(doctors[i])),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: i + 1 < doctors.length
                          ? card(doctors[i + 1])
                          : const SizedBox(),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
              ],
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
                      child: const PatientText('السابق'),
                    ),
                    Text('$page / $lastPage'),
                    TextButton(
                      onPressed: busy || page >= lastPage
                          ? null
                          : () {
                              page++;
                              load();
                            },
                      child: const PatientText('التالي'),
                    ),
                  ],
                ),
              const SizedBox(height: 90),
            ],
          ),
        ),
      ),
    );
  }
}
