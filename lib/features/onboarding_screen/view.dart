import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/shared_widgets/thera_button.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';
import '../login/view.dart';
import '../register_pages/first_register_screen/view.dart';

class OnBoardingScreensPage extends StatefulWidget {
  const OnBoardingScreensPage({super.key, this.onComplete});

  final VoidCallback? onComplete;

  @override
  State<OnBoardingScreensPage> createState() => _OnBoardingScreensPageState();
}

class _OnBoardingScreensPageState extends State<OnBoardingScreensPage> {
  final pageController = PageController();
  int currentPage = 0;

  static const pages = [
    _OnboardingPageData(
      image: 'assets/images/doctorImageInFirstBoardingScreen.png',
      title: 'احجز موعدك بسهولة',
      description:
          'ابحث حسب التخصص، واستعرض الأوقات المتاحة، وتابع تفاصيل موعدك من مكان واحد.',
      icon: Icons.calendar_month_outlined,
    ),
    _OnboardingPageData(
      image: 'assets/images/list_image.png',
      title: 'سجلك الصحي معك',
      description:
          'ارجع لزياراتك ووصفاتك، وافتح نتائج الفحوصات بعد نشرها من الجهة.',
      icon: Icons.folder_copy_outlined,
    ),
    _OnboardingPageData(
      image: 'assets/images/Group 2.png',
      title: 'تابع رعاية عيلتك',
      description:
          'بدّل بين ملفك والملفات المصرّح لك فيها، وتأكد لمين الموعد أو الفحص قبل المتابعة.',
      icon: Icons.family_restroom_outlined,
    ),
  ];

  bool get isLastPage => currentPage == pages.length - 1;

  void finish(Widget destination) {
    widget.onComplete?.call();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => destination));
  }

  void next() {
    if (isLastPage) {
      finish(const LoginPage());
      return;
    }
    pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TheraScaffold(
      body: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => finish(const LoginPage()),
              child: Text('تخطّي'.tr(context)),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: pageController,
              itemCount: pages.length,
              onPageChanged: (page) => setState(() => currentPage = page),
              itemBuilder: (context, index) =>
                  _OnboardingPage(data: pages[index]),
            ),
          ),
          SmoothPageIndicator(
            controller: pageController,
            count: pages.length,
            effect: const ExpandingDotsEffect(
              activeDotColor: AppColors.cobalt,
              dotColor: AppColors.line,
              dotHeight: 8,
              dotWidth: 8,
              expansionFactor: 3,
              spacing: 8,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          TheraButton(
            label: (isLastPage ? 'ابدأ الآن' : 'التالي').tr(context),
            icon: isLastPage ? Icons.arrow_forward_rounded : null,
            onPressed: next,
          ),
          if (isLastPage) ...[
            const SizedBox(height: AppSpacing.sm),
            TheraButton(
              label: 'إنشاء حساب جديد'.tr(context),
              secondary: true,
              onPressed: () => finish(const FirstRegisterPage()),
            ),
          ] else
            const SizedBox(height: 64),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppColors.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(31),
                child: Image.asset(data.image, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.cobalt.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadii.medium),
            ),
            child: Icon(data.icon, color: AppColors.cobalt),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            data.title.tr(context),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            data.description.tr(context),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.image,
    required this.title,
    required this.description,
    required this.icon,
  });

  final String image;
  final String title;
  final String description;
  final IconData icon;
}
